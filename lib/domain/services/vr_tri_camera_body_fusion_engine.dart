import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import '../../utils/constants/vr_avatar_constants.dart';
import '../../utils/enums/vr_accessibility_posture_mode.dart';
import '../../utils/enums/vr_body_posture_state.dart';
import '../../utils/enums/vr_camera_stream_role.dart';
import '../models/vr_accessibility_profile.dart';
import '../models/vr_avatar_pose.dart';
import '../models/vr_camera_landmark_frame.dart';
import '../models/vr_full_body_kinematic_state.dart';
import '../models/vr_ultrasonic_range_sample.dart';
import '../models/vr_user_anthropometry.dart';

/// Real-time sensor-fusion engine that combines the **3 Smartphone Cameras**,
/// **2 IMUs**, and **Ultrasonic Inter-Device Ranging** to solve:
///
/// 1. **User Stature & Anthropometry ($H_{\text{user}}$):**
///    By closing the vertical kinematic loop from the Floor ($y=0$) through the
///    Joystick Rear Camera ($H_{\text{joy}}$) and the Joystick Front Camera +
///    Ultrasonic ToF ($\Delta H_{\text{head}-\text{joy}}$) up to the Visor
///    ($H_{\text{head}} = H_{\text{joy}} + \Delta H_{\text{head}-\text{joy}}$),
///    cross-validated against the Visor Front World Camera (`visorFrontWorld`).
/// 2. **Head Height ($H_{\text{head}}$) & Posture (`standing`, `walking`, `crouching`, `seated`, `jumping`):**
///    Tracks physical head elevation relative to the calibrated standing eye height,
///    with optional universal accessibility compensation (`seatedWheelchair`
///    virtual eye-height boost and `oneHandedReach` reach multiplier).
/// 3. **6DoF Joystick / Arm Kinematics ($\mathbf{p}_{\text{joy}} - \mathbf{p}_{\text{head}}$):**
///    Combines the direction ray from Camera 3 (`joystickFrontUpperBody`) with
///    the metric ultrasonic range $r_{\text{acoustic}}$ (and monocular visor width)
///    to solve shoulder flexion and abduction angles (`leftArmFlexion`, `rightArmFlexion`, etc.).
/// 4. **3D Foot Tracking & Locomotion ($\mathbf{p}_{\text{foot},L}, \mathbf{p}_{\text{foot},R}$):**
///    Intersects the rays from Camera 2 (`joystickRearFloor`) with the ground
///    plane at depth $-H_{\text{joy}}$ to track left/right foot swing and walking cadence.
class VrTriCameraBodyFusionEngine {
  VrTriCameraBodyFusionEngine({
    double initialStatureMeters = VrAvatarConstants.defaultUserStatureMeters,
    this.accessibilityProfile = const VrAccessibilityProfile.standard(),
    this.minObservationConfidence =
        VrAvatarConstants.minValidCameraObservationConfidence,
    this.maxObservationAgeMicros =
        VrAvatarConstants.maxCameraObservationAgeMicros,
    this.maxCrossCameraSyncSkewMicros =
        VrAvatarConstants.maxCrossCameraSyncSkewMicros,
  }) : assert(minObservationConfidence > 0.0 && minObservationConfidence <= 1.0),
       assert(maxObservationAgeMicros > 0),
       assert(maxCrossCameraSyncSkewMicros >= 0),
       _anthropometry = VrUserAnthropometry.fromStature(initialStatureMeters),
       _smoothedHeadHeightMeters =
           initialStatureMeters - VrAvatarConstants.eyeToCrownOffsetMeters,
       _smoothedJoystickHeightMeters =
           (initialStatureMeters - VrAvatarConstants.eyeToCrownOffsetMeters) *
           VrAvatarConstants.defaultJoystickToEyeHeightRatio {
    _headHeightChannel.snapTo(_smoothedHeadHeightMeters);
    _joyHeightChannel.snapTo(_smoothedJoystickHeightMeters);
    _joyRelHeadChannel.snapTo(_smoothedJoystickRelHead);
    _leftFootChannel.snapTo(_smoothedLeftFoot);
    _rightFootChannel.snapTo(_smoothedRightFoot);
  }

  VrAccessibilityProfile accessibilityProfile;
  final double minObservationConfidence;
  final int maxObservationAgeMicros;
  final int maxCrossCameraSyncSkewMicros;
  VrUserAnthropometry _anthropometry;
  double _smoothedHeadHeightMeters;
  double _smoothedJoystickHeightMeters;
  Vector3 _smoothedJoystickRelHead = Vector3(
    0.0,
    VrAvatarConstants.defaultJoystickRelHeadY,
    VrAvatarConstants.defaultJoystickRelHeadZ,
  );
  Vector3 _smoothedLeftFoot = Vector3(
    -VrAvatarConstants.defaultFootLateralOffsetMeters,
    0.0,
    0.0,
  );
  Vector3 _smoothedRightFoot = Vector3(
    VrAvatarConstants.defaultFootLateralOffsetMeters,
    0.0,
    0.0,
  );
  final _ScalarOneEuroSpikeChannel _headHeightChannel =
      _ScalarOneEuroSpikeChannel(
        maxSpeedPerSec: VrAvatarConstants.maxHeadSpeedMetersPerSec,
      );
  final _ScalarOneEuroSpikeChannel _joyHeightChannel =
      _ScalarOneEuroSpikeChannel(
        maxSpeedPerSec: VrAvatarConstants.maxHandRelHeadSpeedMetersPerSec,
      );
  final _Vector3OneEuroSpikeChannel _joyRelHeadChannel =
      _Vector3OneEuroSpikeChannel(
        maxSpeedMetersPerSec: VrAvatarConstants.maxHandRelHeadSpeedMetersPerSec,
      );
  final _Vector3OneEuroSpikeChannel _leftFootChannel =
      _Vector3OneEuroSpikeChannel(
        maxSpeedMetersPerSec: VrAvatarConstants.maxFootSpeedMetersPerSec,
      );
  final _Vector3OneEuroSpikeChannel _rightFootChannel =
      _Vector3OneEuroSpikeChannel(
        maxSpeedMetersPerSec: VrAvatarConstants.maxFootSpeedMetersPerSec,
      );
  Vector3 _prevCom = Vector3.zero();
  Vector3 _smoothedComGroundVelocity = Vector3.zero();
  bool _hasPrevCom = false;
  double _stridePhaseRadians = 0.0;
  int _standingCalibrationSamples = 0;
  int _referenceClockMicros = 0;
  bool _hasReferenceClock = false;
  VrCameraLandmarkFrame? _lastCalibratedVisorFrame;
  VrCameraLandmarkFrame? _lastCalibratedRearFloorFrame;
  int? _lastCalibratedVisorTimestampMicros;
  int? _lastCalibratedRearFloorTimestampMicros;

  VrUserAnthropometry get anthropometry => _anthropometry;

  /// Explicitly calibrates user anthropometry from a measured standing head height.
  void calibrateFromStandingHeadHeight(double headHeightMeters) {
    _anthropometry = VrUserAnthropometry.fromStandingHeadHeight(
      headHeightMeters,
      isCalibrated: true,
      calibrationConfidence: 1.0,
    );
    _smoothedHeadHeightMeters = _anthropometry.standingEyeHeightMeters;
    _headHeightChannel.snapTo(_smoothedHeadHeightMeters);
  }

  /// Advances the tri-camera + ultrasonic fusion filter by [dtSeconds] and
  /// returns the solved [VrFullBodyKinematicState].
  ///
  /// Observations must match their expected [VrCameraStreamRole], meet
  /// [minObservationConfidence], and (when timestamped) fall within
  /// [maxObservationAgeMicros] of [nowMicros] and [maxCrossCameraSyncSkewMicros]
  /// across fused streams. Standing stature auto-calibration additionally
  /// requires verified grounded feet from Camera 2 and fresh, non-replayed frames.
  VrFullBodyKinematicState update({
    required double dtSeconds,
    VrCameraLandmarkFrame? visorFrontWorldFrame,
    VrCameraLandmarkFrame? joystickRearFloorFrame,
    VrCameraLandmarkFrame? joystickFrontUpperBodyFrame,
    VrUltrasonicRangeSample? ultrasonicRange,
    bool isOneHandedLaserMode = false,
    int? nowMicros,
  }) {
    final dt = dtSeconds.clamp(
      VrAvatarConstants.minFilterDtSeconds,
      VrAvatarConstants.maxFilterDtSeconds,
    );
    _advanceReferenceClock(
      dtSeconds: dt,
      nowMicros: nowMicros,
      visorFrontWorldFrame: visorFrontWorldFrame,
      joystickRearFloorFrame: joystickRearFloorFrame,
      joystickFrontUpperBodyFrame: joystickFrontUpperBodyFrame,
      ultrasonicRange: ultrasonicRange,
    );

    final validVisor = _validateCameraFrame(
      visorFrontWorldFrame,
      VrCameraStreamRole.visorFrontWorld,
    );
    final validRearFloor = _validateCameraFrame(
      joystickRearFloorFrame,
      VrCameraStreamRole.joystickRearFloor,
    );
    final validFrontUpper = _validateCameraFrame(
      joystickFrontUpperBodyFrame,
      VrCameraStreamRole.joystickFrontUpperBody,
    );
    final validUltrasonic = _validateUltrasonicSample(ultrasonicRange);

    // -------------------------------------------------------------------------
    // STEP 1: Solve 3D vector between Joystick and Head (Camera 3 + Ultrasonic)
    // -------------------------------------------------------------------------
    var headToJoyDistance = _smoothedJoystickRelHead.length;
    final frontHasWidth =
        validFrontUpper?.visorNormalizedWidth != null &&
        validFrontUpper!.visorNormalizedWidth! >
            VrAvatarConstants.minVisorNormalizedWidth;
    if (validUltrasonic != null) {
      // Ultrasonic TW-ToF gives high-precision metric distance (±1-2 cm)
      if (frontHasWidth &&
          _areTimestampsSynchronized(
            validFrontUpper.timestampMicros,
            validUltrasonic.timestampMicros,
          )) {
        final visualDist = _monocularVisorDistance(validFrontUpper);
        // Fuse 80% ultrasonic ToF + 20% visual apparent visor width
        headToJoyDistance =
            validUltrasonic.distanceMeters *
                VrAvatarConstants.ultrasonicRangeFusionWeight +
            visualDist * VrAvatarConstants.visualVisorDistanceFusionWeight;
      } else {
        headToJoyDistance = validUltrasonic.distanceMeters;
      }
    } else if (frontHasWidth) {
      headToJoyDistance = _monocularVisorDistance(validFrontUpper);
    }

    Vector3 targetJoyRelHead = _smoothedJoystickRelHead.clone();
    if (validFrontUpper != null && validFrontUpper.visorCenterUv != null) {
      // Ray from Joystick Front Camera pointing up toward the Visor/Head
      final rayJoyToHead = validFrontUpper.worldRayForUv(
        validFrontUpper.visorCenterUv!,
      );
      // Vector from Head to Joystick is opposite to rayJoyToHead
      targetJoyRelHead = -rayJoyToHead * headToJoyDistance;
      // Ensure physically plausible vertical & forward quadrant when looking up
      if (targetJoyRelHead.y > VrAvatarConstants.maxJoyAboveHeadFlipThresholdY) {
        targetJoyRelHead.y = -targetJoyRelHead.y.abs();
      }
    } else if (validVisor != null &&
        validVisor.observedJoystickUvInVisor != null) {
      // Ray from Visor Front Camera down toward the Joystick
      final rayHeadToJoy = validVisor.worldRayForUv(
        validVisor.observedJoystickUvInVisor!,
      );
      targetJoyRelHead = rayHeadToJoy * headToJoyDistance;
    } else if (validUltrasonic != null) {
      final dir = _smoothedJoystickRelHead.length > 1e-4
          ? _smoothedJoystickRelHead.normalized()
          : Vector3(0.0, -0.75, -0.66);
      targetJoyRelHead = dir * headToJoyDistance;
    }

    final joyRelSample = _joyRelHeadChannel.filter(targetJoyRelHead, dt);
    _smoothedJoystickRelHead = joyRelSample.value;
    final deltaHeadMinusJoyY = (-_smoothedJoystickRelHead.y).clamp(
      VrAvatarConstants.minHeadToJoyVerticalMeters,
      VrAvatarConstants.maxHeadToJoyVerticalMeters,
    );
    final joyHorizontalForwardDist = math.max(
      VrAvatarConstants.minJoyHorizontalForwardMeters,
      math.sqrt(
        _smoothedJoystickRelHead.x * _smoothedJoystickRelHead.x +
            _smoothedJoystickRelHead.z * _smoothedJoystickRelHead.z,
      ),
    );

    // -------------------------------------------------------------------------
    // STEP 2: Solve Joystick Height above Floor H_joy (Camera 2 -> Floor & Feet)
    // -------------------------------------------------------------------------
    var estimatedJoyHeight = _smoothedJoystickHeightMeters;
    var hasCamera2FloorEstimate = false;

    if (validRearFloor != null) {
      final leftUv = validRearFloor.leftFootUv;
      final rightUv = validRearFloor.rightFootUv;
      final footMidUv = (leftUv != null && rightUv != null)
          ? (leftUv + rightUv) * 0.5
          : (leftUv ?? rightUv);

      if (footMidUv != null) {
        final footRay = validRearFloor.worldRayForUv(footMidUv);
        // The ray points downward toward the ankles on the floor (footRay.y < 0).
        final horizMag = math.sqrt(
          footRay.x * footRay.x + footRay.z * footRay.z,
        );
        if (footRay.y < VrAvatarConstants.minFootDepressionRayY &&
            horizMag > 1e-4) {
          final tanDepression = (-footRay.y) / horizMag;
          // Horizontal distance from the held controller to the ankle column
          estimatedJoyHeight = (joyHorizontalForwardDist * tanDepression).clamp(
            VrAvatarConstants.minCamera2JoyHeightMeters,
            VrAvatarConstants.maxCamera2JoyHeightMeters,
          );
          hasCamera2FloorEstimate = true;
        }
      }
    }

    // -------------------------------------------------------------------------
    // STEP 3: Fuse with Camera 1 (Visor World Camera) to Solve Head Height H_head
    //         and Calibrate User Stature H_user
    // -------------------------------------------------------------------------
    final chainHeadHeight = estimatedJoyHeight + deltaHeadMinusJoyY;
    final hasVisorFloorEstimate =
        validVisor?.observedFloorDistanceMeters != null &&
        validVisor!.observedFloorDistanceMeters!.isFinite &&
        validVisor.observedFloorDistanceMeters! >
            VrAvatarConstants.minVisorFloorDistanceMeters;
    final visorAndRearSynced =
        validVisor != null &&
        validRearFloor != null &&
        _areTimestampsSynchronized(
          validVisor.timestampMicros,
          validRearFloor.timestampMicros,
        );
    double targetHeadHeight;

    if (hasVisorFloorEstimate) {
      final visorFloorDist = validVisor.observedFloorDistanceMeters!;
      if (hasCamera2FloorEstimate && visorAndRearSynced) {
        // Closed-loop fusion of Camera 1 (Visor->Floor) and Camera 2+3+Ultrasonic chain
        targetHeadHeight =
            visorFloorDist * VrAvatarConstants.visorFloorFusionWeight +
            chainHeadHeight * VrAvatarConstants.chainFloorFusionWeight;
        estimatedJoyHeight = (targetHeadHeight - deltaHeadMinusJoyY).clamp(
          VrAvatarConstants.minFusedJoyHeightMeters,
          VrAvatarConstants.maxCamera2JoyHeightMeters,
        );
      } else {
        targetHeadHeight = visorFloorDist;
        estimatedJoyHeight = (targetHeadHeight - deltaHeadMinusJoyY).clamp(
          VrAvatarConstants.minFusedJoyHeightMeters,
          VrAvatarConstants.maxCamera2JoyHeightMeters,
        );
      }
    } else if (hasCamera2FloorEstimate) {
      targetHeadHeight = chainHeadHeight;
    } else {
      targetHeadHeight = _smoothedHeadHeightMeters;
    }

    final prevHeadHeight = _smoothedHeadHeightMeters;
    final headHeightSample = _headHeightChannel.filter(targetHeadHeight, dt);
    final joyHeightSample = _joyHeightChannel.filter(estimatedJoyHeight, dt);
    _smoothedHeadHeightMeters = headHeightSample.value;
    _smoothedJoystickHeightMeters = joyHeightSample.value;
    final verticalHeadVelocity =
        (_smoothedHeadHeightMeters - prevHeadHeight) / dt;

    // Auto-calibrate standing stature ONLY when:
    // 1. Camera 2 explicitly observes grounded feet (never assumed when null),
    // 2. A synchronized metric vertical reference is present (Camera 1 floor or
    //    Camera 2 + ultrasonic/Camera 3 range),
    // 3. The observation is fresh and not a replayed frame/timestamp, and
    // 4. Velocity/spike gates confirm stationary upright posture.
    final verifiedGroundedFeet =
        validRearFloor != null &&
        validRearFloor.leftFootGrounded &&
        validRearFloor.rightFootGrounded &&
        (validRearFloor.leftFootUv != null ||
            validRearFloor.rightFootUv != null);
    final hasSyncedMetricScaleForCalibration =
        verifiedGroundedFeet &&
        ((hasVisorFloorEstimate && visorAndRearSynced) ||
            (hasCamera2FloorEstimate &&
                ((validUltrasonic != null &&
                        _areTimestampsSynchronized(
                          validRearFloor.timestampMicros,
                          validUltrasonic.timestampMicros,
                        )) ||
                    (frontHasWidth &&
                        _areTimestampsSynchronized(
                          validRearFloor.timestampMicros,
                          validFrontUpper.timestampMicros,
                        )))));
    final isFreshCalibrationSample =
        hasSyncedMetricScaleForCalibration &&
        _isNewCalibrationObservation(
          visorFrame: hasVisorFloorEstimate ? validVisor : null,
          rearFloorFrame: validRearFloor,
        );

    if (!headHeightSample.isSpikeHeld &&
        !joyHeightSample.isSpikeHeld &&
        !joyRelSample.isSpikeHeld &&
        isFreshCalibrationSample &&
        _smoothedHeadHeightMeters >=
            VrAvatarConstants.minCalibrationStandingEyeHeightMeters &&
        _smoothedHeadHeightMeters <=
            VrAvatarConstants.maxCalibrationStandingEyeHeightMeters &&
        verticalHeadVelocity.abs() <
            VrAvatarConstants.maxCalibrationVerticalVelocityMetersPerSec) {
      if (!_anthropometry.isCalibrated ||
          _smoothedHeadHeightMeters >
              _anthropometry.standingEyeHeightMeters +
                  VrAvatarConstants.calibrationHeightGainMarginMeters) {
        _recordCalibrationObservation(
          visorFrame: hasVisorFloorEstimate ? validVisor : null,
          rearFloorFrame: validRearFloor,
        );
        _standingCalibrationSamples++;
        if (_standingCalibrationSamples >=
            VrAvatarConstants.minCalibrationRequiredSamples) {
          final sampleConf =
              (_standingCalibrationSamples /
                      VrAvatarConstants.calibrationTargetSampleCount)
                  .clamp(VrAvatarConstants.minCalibrationConfidence, 1.0);
          final sensorConf = hasVisorFloorEstimate
              ? math.min(validVisor.confidence, validRearFloor.confidence)
              : validRearFloor.confidence;
          final conf = math
              .min(sampleConf, sensorConf)
              .clamp(VrAvatarConstants.minCalibrationConfidence, 1.0);
          final blendedEyeHeight = _anthropometry.isCalibrated
              ? (_anthropometry.standingEyeHeightMeters *
                        VrAvatarConstants.calibratedHeightRetentionWeight +
                    _smoothedHeadHeightMeters *
                        VrAvatarConstants.calibratedHeightUpdateWeight)
              : _smoothedHeadHeightMeters;
          _anthropometry = VrUserAnthropometry.fromStandingHeadHeight(
            blendedEyeHeight,
            isCalibrated: true,
            calibrationConfidence: conf,
          );
        }
      }
    }

    // -------------------------------------------------------------------------
    // STEP 4: Solve 3D Foot Positions & Gait Swing from Camera 2 (Joystick Rear)
    // -------------------------------------------------------------------------
    var leftFootPos = _smoothedLeftFoot.clone();
    var rightFootPos = _smoothedRightFoot.clone();

    if (validRearFloor != null) {
      final joyWorldPos = Vector3(
        _smoothedJoystickRelHead.x,
        _smoothedJoystickHeightMeters,
        _smoothedJoystickRelHead.z,
      );
      final centerRay = validRearFloor.worldRayForUv(
        Vector2(0.5, 0.5),
      );
      if (validRearFloor.leftFootUv != null) {
        leftFootPos = _projectFootRayToGround(
          joyWorldPos: joyWorldPos,
          centerRay: centerRay,
          ray: validRearFloor.worldRayForUv(
            validRearFloor.leftFootUv!,
          ),
          grounded: validRearFloor.leftFootGrounded,
          defaultLateralOffset: -VrAvatarConstants.defaultFootLateralOffsetMeters,
        );
      }
      if (validRearFloor.rightFootUv != null) {
        rightFootPos = _projectFootRayToGround(
          joyWorldPos: joyWorldPos,
          centerRay: centerRay,
          ray: validRearFloor.worldRayForUv(
            validRearFloor.rightFootUv!,
          ),
          grounded: validRearFloor.rightFootGrounded,
          defaultLateralOffset: VrAvatarConstants.defaultFootLateralOffsetMeters,
        );
      }
    }

    final prevLeftZ = _smoothedLeftFoot.z;
    final prevRightZ = _smoothedRightFoot.z;
    final leftFootSample = _leftFootChannel.filter(leftFootPos, dt);
    final rightFootSample = _rightFootChannel.filter(rightFootPos, dt);
    _smoothedLeftFoot = leftFootSample.value;
    _smoothedRightFoot = rightFootSample.value;
    final anySpikeHeld =
        headHeightSample.isSpikeHeld ||
        joyHeightSample.isSpikeHeld ||
        joyRelSample.isSpikeHeld ||
        leftFootSample.isSpikeHeld ||
        rightFootSample.isSpikeHeld;

    // Leg swing angles (radians) from anteroposterior foot offset relative to hip
    final legLen = math.max(
      VrAvatarConstants.minEffectiveLegLengthMeters,
      _anthropometry.legLengthMeters,
    );
    final leftLegSwing = (-_smoothedLeftFoot.z / legLen).clamp(
      -VrAvatarConstants.maxLegSwingRadians,
      VrAvatarConstants.maxLegSwingRadians,
    );
    final rightLegSwing = (-_smoothedRightFoot.z / legLen).clamp(
      -VrAvatarConstants.maxLegSwingRadians,
      VrAvatarConstants.maxLegSwingRadians,
    );

    final footDeltaSpeed =
        ((_smoothedLeftFoot.z - prevLeftZ).abs() +
            (_smoothedRightFoot.z - prevRightZ).abs()) /
        dt;
    final isStepping =
        !(validRearFloor?.leftFootGrounded ?? true) ||
        !(validRearFloor?.rightFootGrounded ?? true) ||
        (leftLegSwing - rightLegSwing).abs() >
            VrAvatarConstants.steppingSwingDiffThresholdRadians ||
        footDeltaSpeed > VrAvatarConstants.steppingFootSpeedThresholdMetersPerSec;

    if (isStepping) {
      _stridePhaseRadians =
          (_stridePhaseRadians +
              dt * VrAvatarConstants.stridePhaseAngularVelocityRadPerSec) %
          (2.0 * math.pi);
    }

    final forwardWalkSpeed = isStepping
        ? ((leftLegSwing - rightLegSwing).abs() *
                      VrAvatarConstants.walkSpeedSwingScale +
                  footDeltaSpeed * VrAvatarConstants.walkSpeedFootVelocityScale)
              .clamp(0.0, VrAvatarConstants.maxWalkSpeedMetersPerSec)
        : 0.0;
    final locomotionVelocity = Vector3(0.0, 0.0, -forwardWalkSpeed);

    // -------------------------------------------------------------------------
    // STEP 5: Apply Universal Accessibility Compensation & Solve Posture/Arm IK
    // -------------------------------------------------------------------------
    final effectiveHeadHeightMeters = accessibilityProfile
        .applyEyeHeightCompensation(_smoothedHeadHeightMeters);
    final compensatedJoyRelHead = accessibilityProfile.applyReachCompensation(
      _smoothedJoystickRelHead,
    );
    final effectiveOneHanded =
        isOneHandedLaserMode ||
        accessibilityProfile.postureMode ==
            VrAccessibilityPostureMode.oneHandedReach;

    final heightRatio =
        _smoothedHeadHeightMeters /
        math.max(1.0, _anthropometry.standingEyeHeightMeters);

    final VrBodyPostureState posture;
    if (accessibilityProfile.postureMode ==
        VrAccessibilityPostureMode.seatedWheelchair) {
      posture = VrBodyPostureState.seated;
    } else if (_smoothedHeadHeightMeters -
                _anthropometry.standingEyeHeightMeters >
            VrAvatarConstants.jumpHeightDeltaThresholdMeters ||
        verticalHeadVelocity >
            VrAvatarConstants.jumpVerticalVelocityThresholdMetersPerSec) {
      posture = VrBodyPostureState.jumping;
    } else if (heightRatio <= VrAvatarConstants.seatedHeightRatioThreshold) {
      posture = VrBodyPostureState.seated;
    } else if (heightRatio <= VrAvatarConstants.crouchingHeightRatioThreshold) {
      posture = VrBodyPostureState.crouching;
    } else if (isStepping) {
      posture = VrBodyPostureState.walking;
    } else {
      posture = VrBodyPostureState.standing;
    }

    final sitFactor =
        ((VrAvatarConstants.crouchingHeightRatioThreshold - heightRatio) /
                (VrAvatarConstants.crouchingHeightRatioThreshold -
                    VrAvatarConstants.seatedHeightRatioThreshold))
            .clamp(0.0, 1.0);

    // Arm flexion & abduction from compensated 3D Joystick position relative to shoulders
    final shoulderDrop =
        VrAvatarConstants.shoulderDropToStatureRatio *
        _anthropometry.statureMeters;
    final handRelShoulderY = compensatedJoyRelHead.y + shoulderDrop;
    final handForwardDist = math.max(
      VrAvatarConstants.minHandForwardDistanceMeters,
      -compensatedJoyRelHead.z,
    );
    final armElevationAngle =
        math.atan2(handRelShoulderY, handForwardDist) +
        (math.pi * VrAvatarConstants.armElevationBiasPiFraction);
    final clampedFlexion = armElevationAngle.clamp(
      VrAvatarConstants.minArmFlexionRadians,
      VrAvatarConstants.maxArmFlexionRadians,
    );
    final lateralOffset = compensatedJoyRelHead.x;
    final rightAbduction =
        (lateralOffset * VrAvatarConstants.armAbductionLateralGain).clamp(
          VrAvatarConstants.minArmAbductionRadians,
          VrAvatarConstants.maxArmAbductionRadians,
        );
    final leftAbduction = effectiveOneHanded
        ? VrAvatarConstants.oneHandedIdleLeftAbductionRadians
        : (-lateralOffset * VrAvatarConstants.armAbductionLateralGain).clamp(
            VrAvatarConstants.minArmAbductionRadians,
            VrAvatarConstants.maxArmAbductionRadians,
          );
    final leftFlexion = effectiveOneHanded
        ? (-rightLegSwing * VrAvatarConstants.oneHandedCounterSwingFactor)
        : clampedFlexion;

    final avatarPose = VrAvatarPose(
      sit: sitFactor,
      lean: posture == VrBodyPostureState.crouching
          ? VrAvatarConstants.crouchingLeanRadians
          : VrAvatarConstants.standingLeanRadians,
      bob: isStepping
          ? math.sin(_stridePhaseRadians * 2.0).abs() *
                VrAvatarConstants.walkingBobAmplitudeMeters
          : 0.0,
      leftArmFlexion: leftFlexion,
      leftArmAbduction: leftAbduction,
      rightArmFlexion: clampedFlexion,
      rightArmAbduction: rightAbduction,
      leftLegSwing: leftLegSwing,
      rightLegSwing: rightLegSwing,
    );

    final balance = _computeWholeBodyComAndXcom(
      dt: dt,
      locomotionVelocity: locomotionVelocity,
      anySpikeHeld: anySpikeHeld,
    );

    return VrFullBodyKinematicState(
      headHeightMeters: effectiveHeadHeightMeters,
      joystickHeightMeters: _smoothedJoystickHeightMeters,
      headToJoystickVerticalMeters: deltaHeadMinusJoyY,
      headToJoystickDistanceMeters: compensatedJoyRelHead.length,
      joystickPositionRelativeToHead: compensatedJoyRelHead,
      leftFootPosition: _smoothedLeftFoot.clone(),
      rightFootPosition: _smoothedRightFoot.clone(),
      locomotionVelocity: locomotionVelocity,
      postureState: posture,
      anthropometry: _anthropometry,
      avatarPose: avatarPose,
      stridePhaseRadians: _stridePhaseRadians,
      centerOfMass: balance.com,
      extrapolatedCenterOfMass: balance.xcom,
      anticipatoryLeanIntent: balance.leanIntent,
      isObservationSpikeHeld: anySpikeHeld,
    );
  }

  ({Vector3 com, Vector3 xcom, Vector2 leanIntent}) _computeWholeBodyComAndXcom({
    required double dt,
    required Vector3 locomotionVelocity,
    required bool anySpikeHeld,
  }) {
    final bosX = 0.5 * (_smoothedLeftFoot.x + _smoothedRightFoot.x);
    final bosZ = 0.5 * (_smoothedLeftFoot.z + _smoothedRightFoot.z);

    final pHead = Vector3(-bosX, _smoothedHeadHeightMeters, -bosZ);
    final hipY = math.min(
      _smoothedHeadHeightMeters * VrAvatarConstants.hipHeightCapRatioToHead,
      _anthropometry.legLengthMeters,
    );
    final pHip = Vector3(
      -bosX * VrAvatarConstants.hipHorizontalFollowFactor,
      hipY,
      -bosZ * VrAvatarConstants.hipHorizontalFollowFactor,
    );
    final pFootL = Vector3(
      _smoothedLeftFoot.x - bosX,
      _smoothedLeftFoot.y,
      _smoothedLeftFoot.z - bosZ,
    );
    final pFootR = Vector3(
      _smoothedRightFoot.x - bosX,
      _smoothedRightFoot.y,
      _smoothedRightFoot.z - bosZ,
    );

    // Winter (2009) biomechanical segment centers of mass:
    final pHat =
        pHip + (pHead - pHip) * VrAvatarConstants.hatComRatioFromHipToHead;
    final pArms =
        pHead + _smoothedJoystickRelHead * VrAvatarConstants.armMidpointFactor;
    final pLegL =
        pFootL + (pHip - pFootL) * VrAvatarConstants.legComRatioFromFootToHip;
    final pLegR =
        pFootR + (pHip - pFootR) * VrAvatarConstants.legComRatioFromFootToHip;

    final com =
        pHat * VrAvatarConstants.headAndTrunkMassFraction +
        pArms * VrAvatarConstants.bothArmsMassFraction +
        (pLegL + pLegR) * VrAvatarConstants.singleLegMassFraction;

    if (!_hasPrevCom) {
      _prevCom = com.clone();
      _hasPrevCom = true;
    } else if (!anySpikeHeld) {
      final rawVel = Vector3(
        (com.x - _prevCom.x) / dt,
        0.0,
        (com.z - _prevCom.z) / dt,
      );
      final velAlpha = (dt * VrAvatarConstants.comVelocitySmoothingHz).clamp(
        VrAvatarConstants.minFilterBlendFactor,
        1.0,
      );
      _smoothedComGroundVelocity =
          _smoothedComGroundVelocity * (1.0 - velAlpha) + rawVel * velAlpha;
      _prevCom = com.clone();
    }

    // Hof et al. (2005) inverted-pendulum Extrapolated Center of Mass (XCoM):
    //   omega_0 = sqrt(g / h_CoM),  XCoM = p_CoM_ground + v_CoM_ground / omega_0
    final omega0 = math.sqrt(
      VrAvatarConstants.standardGravityMetersPerSec2 /
          math.max(VrAvatarConstants.minPendulumComHeightMeters, com.y),
    );
    final totalGroundVelX =
        _smoothedComGroundVelocity.x + locomotionVelocity.x;
    final totalGroundVelZ =
        _smoothedComGroundVelocity.z + locomotionVelocity.z;
    final xcom = Vector3(
      com.x + totalGroundVelX / omega0,
      0.0,
      com.z + totalGroundVelZ / omega0,
    );
    final leanIntent = Vector2(
      (xcom.x / VrAvatarConstants.maxAnticipatoryLeanSpanMeters).clamp(
        -1.0,
        1.0,
      ),
      (-xcom.z / VrAvatarConstants.maxAnticipatoryLeanSpanMeters).clamp(
        -1.0,
        1.0,
      ),
    );
    return (com: com, xcom: xcom, leanIntent: leanIntent);
  }

  double _monocularVisorDistance(VrCameraLandmarkFrame frame) {
    final normWidth =
        (frame.visorNormalizedWidth ??
                VrAvatarConstants.defaultFallbackVisorNormalizedWidth)
            .clamp(
              VrAvatarConstants.minClampedVisorNormalizedWidth,
              VrAvatarConstants.maxClampedVisorNormalizedWidth,
            );
    final halfFovTan = math.tan(frame.horizontalFovRadians * 0.5);
    final dist =
        VrAvatarConstants.defaultVisorPhysicalWidthMeters /
        (2.0 * normWidth * halfFovTan);
    return dist.clamp(
      VrAvatarConstants.minValidAcousticDistanceMeters,
      VrAvatarConstants.maxValidAcousticDistanceMeters,
    );
  }

  Vector3 _projectFootRayToGround({
    required Vector3 joyWorldPos,
    required Vector3 centerRay,
    required Vector3 ray,
    required bool grounded,
    required double defaultLateralOffset,
  }) {
    final footPlaneY = grounded
        ? 0.0
        : VrAvatarConstants.liftedFootPlaneHeightMeters;
    if (ray.y >= VrAvatarConstants.minGroundProjectionRaySlopeY ||
        centerRay.y >= VrAvatarConstants.minGroundProjectionRaySlopeY) {
      return Vector3(defaultLateralOffset, footPlaneY, 0.0);
    }
    final tCenter = ((0.0 - joyWorldPos.y) / centerRay.y).clamp(
      VrAvatarConstants.minFootRayDistanceMeters,
      VrAvatarConstants.maxFootRayDistanceMeters,
    );
    final centerHit = joyWorldPos + centerRay * tCenter;

    final tFoot = ((footPlaneY - joyWorldPos.y) / ray.y).clamp(
      VrAvatarConstants.minFootRayDistanceMeters,
      VrAvatarConstants.maxFootRayDistanceMeters,
    );
    final footHit = joyWorldPos + ray * tFoot;
    final rel = footHit - centerHit;

    return Vector3(
      rel.x.clamp(
        -VrAvatarConstants.maxFootLateralReachMeters,
        VrAvatarConstants.maxFootLateralReachMeters,
      ),
      footPlaneY,
      rel.z.clamp(
        -VrAvatarConstants.maxFootForwardReachMeters,
        VrAvatarConstants.maxFootForwardReachMeters,
      ),
    );
  }

  void _advanceReferenceClock({
    required double dtSeconds,
    required int? nowMicros,
    required VrCameraLandmarkFrame? visorFrontWorldFrame,
    required VrCameraLandmarkFrame? joystickRearFloorFrame,
    required VrCameraLandmarkFrame? joystickFrontUpperBodyFrame,
    required VrUltrasonicRangeSample? ultrasonicRange,
  }) {
    final dtMicros = (dtSeconds * VrAvatarConstants.microsecondsPerSecond)
        .round();
    if (nowMicros != null && nowMicros >= 0) {
      _referenceClockMicros = _hasReferenceClock
          ? math.max(_referenceClockMicros, nowMicros)
          : nowMicros;
      _hasReferenceClock = true;
      return;
    }

    int? maxCandidateTs;
    for (final ts in <int?>[
      visorFrontWorldFrame?.timestampMicros,
      joystickRearFloorFrame?.timestampMicros,
      joystickFrontUpperBodyFrame?.timestampMicros,
      ultrasonicRange?.timestampMicros,
    ]) {
      if (ts != null && ts >= 0) {
        if (maxCandidateTs == null || ts > maxCandidateTs) {
          maxCandidateTs = ts;
        }
      }
    }

    if (_hasReferenceClock) {
      _referenceClockMicros += dtMicros;
      if (maxCandidateTs != null && maxCandidateTs > _referenceClockMicros) {
        _referenceClockMicros = maxCandidateTs;
      }
    } else if (maxCandidateTs != null) {
      _referenceClockMicros = maxCandidateTs;
      _hasReferenceClock = true;
    }
  }

  VrCameraLandmarkFrame? _validateCameraFrame(
    VrCameraLandmarkFrame? frame,
    VrCameraStreamRole expectedRole,
  ) {
    if (frame == null) return null;
    if (frame.role != expectedRole) return null;
    if (!frame.confidence.isFinite ||
        frame.confidence < minObservationConfidence ||
        frame.confidence > 1.0) {
      return null;
    }
    if (!frame.horizontalFovRadians.isFinite ||
        frame.horizontalFovRadians <= 0.0 ||
        frame.horizontalFovRadians >= math.pi ||
        !frame.verticalFovRadians.isFinite ||
        frame.verticalFovRadians <= 0.0 ||
        frame.verticalFovRadians >= math.pi) {
      return null;
    }
    final q = frame.cameraOrientation.storage;
    if (!q[0].isFinite ||
        !q[1].isFinite ||
        !q[2].isFinite ||
        !q[3].isFinite ||
        frame.cameraOrientation.length2 < 1e-8) {
      return null;
    }
    final ts = frame.timestampMicros;
    if (ts != null) {
      if (ts < 0) return null;
      if (_hasReferenceClock) {
        final ageMicros = _referenceClockMicros - ts;
        if (ageMicros > maxObservationAgeMicros ||
            ageMicros < -maxCrossCameraSyncSkewMicros) {
          return null;
        }
      }
    }
    return frame;
  }

  VrUltrasonicRangeSample? _validateUltrasonicSample(
    VrUltrasonicRangeSample? sample,
  ) {
    if (sample == null || !sample.isValidReach) return null;
    final ts = sample.timestampMicros;
    if (ts != null) {
      if (ts < 0) return null;
      if (_hasReferenceClock) {
        final ageMicros = _referenceClockMicros - ts;
        if (ageMicros > maxObservationAgeMicros ||
            ageMicros < -maxCrossCameraSyncSkewMicros) {
          return null;
        }
      }
    }
    return sample;
  }

  bool _areTimestampsSynchronized(int? tsA, int? tsB) {
    if (tsA == null || tsB == null) return true;
    return (tsA - tsB).abs() <= maxCrossCameraSyncSkewMicros;
  }

  bool _isNewCalibrationObservation({
    required VrCameraLandmarkFrame? visorFrame,
    required VrCameraLandmarkFrame rearFloorFrame,
  }) {
    if (identical(rearFloorFrame, _lastCalibratedRearFloorFrame)) {
      return false;
    }
    final rearTs = rearFloorFrame.timestampMicros;
    if (rearTs != null &&
        _lastCalibratedRearFloorTimestampMicros != null &&
        rearTs <= _lastCalibratedRearFloorTimestampMicros!) {
      return false;
    }
    if (visorFrame != null) {
      if (identical(visorFrame, _lastCalibratedVisorFrame)) {
        return false;
      }
      final visorTs = visorFrame.timestampMicros;
      if (visorTs != null &&
          _lastCalibratedVisorTimestampMicros != null &&
          visorTs <= _lastCalibratedVisorTimestampMicros!) {
        return false;
      }
    }
    return true;
  }

  void _recordCalibrationObservation({
    required VrCameraLandmarkFrame? visorFrame,
    required VrCameraLandmarkFrame rearFloorFrame,
  }) {
    _lastCalibratedRearFloorFrame = rearFloorFrame;
    if (rearFloorFrame.timestampMicros != null) {
      _lastCalibratedRearFloorTimestampMicros = rearFloorFrame.timestampMicros;
    }
    if (visorFrame != null) {
      _lastCalibratedVisorFrame = visorFrame;
      if (visorFrame.timestampMicros != null) {
        _lastCalibratedVisorTimestampMicros = visorFrame.timestampMicros;
      }
    }
  }
}

/// Self-contained scalar Casiez (2012) 1€ low-pass filter paired with a
/// physical velocity spike gate.
class _ScalarOneEuroSpikeChannel {
  _ScalarOneEuroSpikeChannel({required this.maxSpeedPerSec});

  final double maxSpeedPerSec;
  double _x = 0.0;
  double _dx = 0.0;
  double _lastAccepted = 0.0;
  int _rejectedCount = 0;
  bool _initialized = false;

  void snapTo(double v) {
    _x = v;
    _dx = 0.0;
    _lastAccepted = v;
    _rejectedCount = 0;
    _initialized = true;
  }

  ({double value, bool isSpikeHeld}) filter(double raw, double dt) {
    if (!raw.isFinite) {
      return (value: _x, isSpikeHeld: true);
    }
    if (!_initialized) {
      snapTo(raw);
      return (value: _x, isSpikeHeld: false);
    }

    final jumpSpeed = (raw - _lastAccepted).abs() / dt;
    if (jumpSpeed > maxSpeedPerSec &&
        _rejectedCount < VrAvatarConstants.maxConsecutiveSpikeRejections) {
      _rejectedCount++;
      return (value: _x, isSpikeHeld: true);
    }
    _rejectedCount = 0;
    _lastAccepted = raw;

    final rawDx = (raw - _x) / dt;
    final alphaD = _alpha(VrAvatarConstants.bodyOneEuroDerivCutoffHz, dt);
    _dx = alphaD * rawDx + (1.0 - alphaD) * _dx;

    final cutoff =
        VrAvatarConstants.bodyOneEuroMinCutoffHz +
        VrAvatarConstants.bodyOneEuroBeta * _dx.abs();
    final alphaX = _alpha(cutoff, dt);
    _x = alphaX * raw + (1.0 - alphaX) * _x;
    return (value: _x, isSpikeHeld: false);
  }

  static double _alpha(double cutoffHz, double dt) {
    final tau = 1.0 / (2.0 * math.pi * cutoffHz);
    return 1.0 / (1.0 + tau / dt);
  }
}

/// Self-contained 3D Casiez (2012) 1€ low-pass filter paired with a Euclidean
/// velocity spike gate.
class _Vector3OneEuroSpikeChannel {
  _Vector3OneEuroSpikeChannel({required this.maxSpeedMetersPerSec});

  final double maxSpeedMetersPerSec;
  final Vector3 _x = Vector3.zero();
  final Vector3 _dx = Vector3.zero();
  final Vector3 _lastAccepted = Vector3.zero();
  int _rejectedCount = 0;
  bool _initialized = false;

  void snapTo(Vector3 v) {
    _x.setFrom(v);
    _dx.setZero();
    _lastAccepted.setFrom(v);
    _rejectedCount = 0;
    _initialized = true;
  }

  ({Vector3 value, bool isSpikeHeld}) filter(Vector3 raw, double dt) {
    if (!raw.x.isFinite || !raw.y.isFinite || !raw.z.isFinite) {
      return (value: _x.clone(), isSpikeHeld: true);
    }
    if (!_initialized) {
      snapTo(raw);
      return (value: _x.clone(), isSpikeHeld: false);
    }

    final jumpSpeed = raw.distanceTo(_lastAccepted) / dt;
    if (jumpSpeed > maxSpeedMetersPerSec &&
        _rejectedCount < VrAvatarConstants.maxConsecutiveSpikeRejections) {
      _rejectedCount++;
      return (value: _x.clone(), isSpikeHeld: true);
    }
    _rejectedCount = 0;
    _lastAccepted.setFrom(raw);

    final alphaD = _ScalarOneEuroSpikeChannel._alpha(
      VrAvatarConstants.bodyOneEuroDerivCutoffHz,
      dt,
    );
    final rawDxX = (raw.x - _x.x) / dt;
    final rawDxY = (raw.y - _x.y) / dt;
    final rawDxZ = (raw.z - _x.z) / dt;
    _dx.setValues(
      alphaD * rawDxX + (1.0 - alphaD) * _dx.x,
      alphaD * rawDxY + (1.0 - alphaD) * _dx.y,
      alphaD * rawDxZ + (1.0 - alphaD) * _dx.z,
    );

    final speed = _dx.length;
    final cutoff =
        VrAvatarConstants.bodyOneEuroMinCutoffHz +
        VrAvatarConstants.bodyOneEuroBeta * speed;
    final alphaX = _ScalarOneEuroSpikeChannel._alpha(cutoff, dt);
    _x.setValues(
      alphaX * raw.x + (1.0 - alphaX) * _x.x,
      alphaX * raw.y + (1.0 - alphaX) * _x.y,
      alphaX * raw.z + (1.0 - alphaX) * _x.z,
    );
    return (value: _x.clone(), isSpikeHeld: false);
  }
}
