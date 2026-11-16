import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';
import 'package:vrlizate_avatar/vrlizate_avatar.dart';

void main() {
  group('VrUltrasonicTofSolver (Inter-Smartphone Acoustic Ranging)', () {
    test('detects FMCW chirp arrival and solves clock-offset-free TW-ToF distance', () {
      const solver = VrUltrasonicTofSolver(
        sampleRateHz: 48000.0,
        ambientTemperatureCelsius: 20.0,
      );
      final upChirp = solver.generateLinearChirp();
      expect(upChirp.length, 480);

      // Simulate a 0.55 m acoustic distance between Joystick and Visor
      final c = VrUltrasonicTofSolver.speedOfSoundMetersPerSec(20.0);
      const trueDistanceMeters = 0.55;
      final propagationSamples = (trueDistanceMeters / c) * 48000.0; // ~76.9 samples

      // Embed chirp at sample lag 150 in simulated recording buffer
      final buffer = Float64List(1200);
      const trueLag = 150;
      for (var i = 0; i < upChirp.length; i++) {
        buffer[trueLag + i] = upChirp[i];
      }

      final detection = solver.detectChirpArrival(
        recordedPcm: buffer,
        referenceChirp: upChirp,
      );
      expect(detection.sampleIndex, closeTo(trueLag.toDouble(), 0.5));
      expect(detection.snrDb, greaterThan(15.0));

      // Verify BeepBeep TW-ToF cancels arbitrary clock offset (+50,000 samples on Visor)
      const clockOffsetSamples = 50000.0;
      const nAA = 100.0;
      final nAB = nAA + clockOffsetSamples + propagationSamples;
      final nBB = nAB + 2400.0; // 50 ms turnaround on Visor
      final nBA = (nBB - clockOffsetSamples) + propagationSamples;

      final rangeSample = solver.solveTwoWayTimeOfFlight(
        joystickSelfArrivalSample: nAA,
        joystickRemoteArrivalSample: nBA,
        visorRemoteArrivalSample: nAB,
        visorSelfArrivalSample: nBB,
        snrDb: detection.snrDb,
      );

      expect(rangeSample.isValidReach, isTrue);
      expect(rangeSample.distanceMeters, closeTo(trueDistanceMeters, 0.005));
    });
  });

  group('VrTriCameraBodyFusionEngine (3-Camera + Ultrasonic Body Pose & Scale)', () {
    test('calibrates user stature and head height from 3-camera + ultrasonic loop', () {
      final engine = VrTriCameraBodyFusionEngine(initialStatureMeters: 1.70);

      // Camera 3 (Joystick Front/Selfie): tilted upward +45° toward the Visor
      final joyFrontOrientation = Quaternion.axisAngle(
        Vector3(1.0, 0.0, 0.0),
        math.pi * 0.25,
      );
      final cam3 = VrCameraLandmarkFrame(
        role: VrCameraStreamRole.joystickFrontUpperBody,
        cameraOrientation: joyFrontOrientation,
        visorCenterUv: Vector2(0.5, 0.5),
        visorNormalizedWidth: 0.22,
      );

      // Ultrasonic TW-ToF measures 0.62 m between Joystick and Visor
      const ultrasonic = VrUltrasonicRangeSample(
        distanceMeters: 0.62,
        confidence: 0.98,
      );

      // Camera 2 (Joystick Rear): tilted downward -70° toward the floor & feet
      final joyRearOrientation = Quaternion.axisAngle(
        Vector3(1.0, 0.0, 0.0),
        -1.22,
      );
      final cam2 = VrCameraLandmarkFrame(
        role: VrCameraStreamRole.joystickRearFloor,
        cameraOrientation: joyRearOrientation,
        leftFootUv: Vector2(0.42, 0.52),
        rightFootUv: Vector2(0.58, 0.52),
        leftFootGrounded: true,
        rightFootGrounded: true,
      );

      // Camera 1 (Visor Front World): observes floor at 1.68 m
      final cam1 = VrCameraLandmarkFrame(
        role: VrCameraStreamRole.visorFrontWorld,
        cameraOrientation: Quaternion.identity(),
        observedFloorDistanceMeters: 1.68,
      );

      late VrFullBodyKinematicState state;
      for (var i = 0; i < 8; i++) {
        final ts = (i + 1) * 100000;
        state = engine.update(
          dtSeconds: 0.1,
          nowMicros: ts,
          visorFrontWorldFrame: VrCameraLandmarkFrame(
            role: cam1.role,
            cameraOrientation: cam1.cameraOrientation,
            observedFloorDistanceMeters: cam1.observedFloorDistanceMeters,
            confidence: 0.96,
            timestampMicros: ts,
          ),
          joystickRearFloorFrame: VrCameraLandmarkFrame(
            role: cam2.role,
            cameraOrientation: cam2.cameraOrientation,
            leftFootUv: cam2.leftFootUv,
            rightFootUv: cam2.rightFootUv,
            leftFootGrounded: cam2.leftFootGrounded,
            rightFootGrounded: cam2.rightFootGrounded,
            confidence: 0.95,
            timestampMicros: ts,
          ),
          joystickFrontUpperBodyFrame: VrCameraLandmarkFrame(
            role: cam3.role,
            cameraOrientation: cam3.cameraOrientation,
            visorCenterUv: cam3.visorCenterUv,
            visorNormalizedWidth: cam3.visorNormalizedWidth,
            confidence: 0.94,
            timestampMicros: ts,
          ),
          ultrasonicRange: VrUltrasonicRangeSample(
            distanceMeters: ultrasonic.distanceMeters,
            confidence: ultrasonic.confidence,
            timestampMicros: ts,
          ),
        );
      }

      expect(state.anthropometry.isCalibrated, isTrue);
      expect(state.headHeightMeters, greaterThan(1.45));
      expect(state.anthropometry.statureMeters, greaterThan(1.55));
      expect(state.headToJoystickDistanceMeters, closeTo(0.62, 0.08));
      expect(state.postureState, VrBodyPostureState.standing);
    });

    test('detects seated posture and foot walking swing from camera 2', () {
      final engine = VrTriCameraBodyFusionEngine(initialStatureMeters: 1.75)
        ..calibrateFromStandingHeadHeight(1.64);

      final joyRearOrientation = Quaternion.axisAngle(
        Vector3(1.0, 0.0, 0.0),
        -1.15,
      );

      // Simulate alternating foot steps in Camera 2
      final walkingState = engine.update(
        dtSeconds: 0.12,
        visorFrontWorldFrame: VrCameraLandmarkFrame(
          role: VrCameraStreamRole.visorFrontWorld,
          cameraOrientation: Quaternion.identity(),
          observedFloorDistanceMeters: 1.64,
        ),
        joystickRearFloorFrame: VrCameraLandmarkFrame(
          role: VrCameraStreamRole.joystickRearFloor,
          cameraOrientation: joyRearOrientation,
          leftFootUv: Vector2(0.40, 0.25),
          rightFootUv: Vector2(0.60, 0.78),
          leftFootGrounded: false,
          rightFootGrounded: true,
        ),
      );

      expect(walkingState.postureState, VrBodyPostureState.walking);
      expect(walkingState.locomotionVelocity.z, lessThan(0.0));
      expect(
        (walkingState.avatarPose.leftLegSwing -
                walkingState.avatarPose.rightLegSwing)
            .abs(),
        greaterThan(0.05),
      );

      // Now simulate sitting down (head height drops to 1.15 m)
      late VrFullBodyKinematicState seatedState;
      for (var i = 0; i < 10; i++) {
        seatedState = engine.update(
          dtSeconds: 0.15,
          visorFrontWorldFrame: VrCameraLandmarkFrame(
            role: VrCameraStreamRole.visorFrontWorld,
            cameraOrientation: Quaternion.identity(),
            observedFloorDistanceMeters: 1.15,
          ),
        );
      }

      expect(seatedState.postureState, VrBodyPostureState.seated);
      expect(seatedState.avatarPose.sit, greaterThan(0.8));
    });

    test('VrAccessibilityProfile compensates eye elevation and reach in seated/wheelchair mode', () {
      final seatedEngine = VrTriCameraBodyFusionEngine(
        initialStatureMeters: 1.72,
        accessibilityProfile: const VrAccessibilityProfile.seatedOrWheelchair(),
      );

      final state = seatedEngine.update(
        dtSeconds: 0.12,
        visorFrontWorldFrame: VrCameraLandmarkFrame(
          role: VrCameraStreamRole.visorFrontWorld,
          cameraOrientation: Quaternion.identity(),
          observedFloorDistanceMeters: 1.15,
        ),
      );

      expect(state.headHeightMeters, greaterThan(1.45));
      final boostedReach = const VrAccessibilityProfile.oneHanded()
          .applyReachCompensation(Vector3(0.20, -0.10, -0.35));
      expect(boostedReach.length, greaterThan(Vector3(0.20, -0.10, -0.35).length));
    });

    test('spike gate rejects impossible floor-distance glitch without corrupting stature', () {
      final engine = VrTriCameraBodyFusionEngine(initialStatureMeters: 1.72)
        ..calibrateFromStandingHeadHeight(1.61);

      final clean = engine.update(
        dtSeconds: 0.016,
        visorFrontWorldFrame: VrCameraLandmarkFrame(
          role: VrCameraStreamRole.visorFrontWorld,
          cameraOrientation: Quaternion.identity(),
          observedFloorDistanceMeters: 1.61,
        ),
      );
      expect(clean.isObservationSpikeHeld, isFalse);

      // Single-frame 2.05 m floor detection glitch over 16 ms (~27.5 m/s > 9 m/s)
      final glitched = engine.update(
        dtSeconds: 0.016,
        visorFrontWorldFrame: VrCameraLandmarkFrame(
          role: VrCameraStreamRole.visorFrontWorld,
          cameraOrientation: Quaternion.identity(),
          observedFloorDistanceMeters: 2.05,
        ),
      );
      expect(glitched.isObservationSpikeHeld, isTrue);
      expect(glitched.headHeightMeters, closeTo(1.61, 0.02));
      expect(glitched.anthropometry.standingEyeHeightMeters, closeTo(1.61, 1e-4));
    });

    test('computes Winter CoM and Hof XCoM anticipatory forward lean intent', () {
      final engine = VrTriCameraBodyFusionEngine(initialStatureMeters: 1.75)
        ..calibrateFromStandingHeadHeight(1.64);

      final joyRearOrientation = Quaternion.axisAngle(
        Vector3(1.0, 0.0, 0.0),
        -1.15,
      );

      final idle = engine.update(
        dtSeconds: 0.05,
        visorFrontWorldFrame: VrCameraLandmarkFrame(
          role: VrCameraStreamRole.visorFrontWorld,
          cameraOrientation: Quaternion.identity(),
          observedFloorDistanceMeters: 1.64,
        ),
      );
      expect(idle.centerOfMass.y, greaterThan(0.75));
      expect(idle.centerOfMass.y, lessThan(1.30));

      // User leans/steps forward relative to feet (feet appear behind center in Camera 2)
      final leaning = engine.update(
        dtSeconds: 0.08,
        visorFrontWorldFrame: VrCameraLandmarkFrame(
          role: VrCameraStreamRole.visorFrontWorld,
          cameraOrientation: Quaternion.identity(),
          observedFloorDistanceMeters: 1.64,
        ),
        joystickRearFloorFrame: VrCameraLandmarkFrame(
          role: VrCameraStreamRole.joystickRearFloor,
          cameraOrientation: joyRearOrientation,
          leftFootUv: Vector2(0.42, 0.78),
          rightFootUv: Vector2(0.58, 0.78),
          leftFootGrounded: true,
          rightFootGrounded: true,
        ),
      );

      // Forward (-Z) CoM velocity causes XCoM.z to lead CoM.z and produce +Y forward intent
      expect(leaning.centerOfMass.z, lessThan(idle.centerOfMass.z));
      expect(leaning.extrapolatedCenterOfMass.z, lessThan(leaning.centerOfMass.z));
      expect(leaning.anticipatoryLeanIntent.y, greaterThan(0.15));
    });

    test('rejects zero-confidence, wrong-role, visor-only ungrounded, replayed, and stale observations (A08)', () {
      // 1. Exact audit repro: confidence=0 frame repeated 120 times cannot move head height or calibrate.
      final zeroConfEngine = VrTriCameraBodyFusionEngine(initialStatureMeters: 1.72);
      final zeroFrame = VrCameraLandmarkFrame(
        role: VrCameraStreamRole.visorFrontWorld,
        cameraOrientation: Quaternion.identity(),
        observedFloorDistanceMeters: 1.80,
        confidence: 0.0,
      );
      late VrFullBodyKinematicState zeroState;
      for (var i = 0; i < 120; i++) {
        zeroState = zeroConfEngine.update(
          dtSeconds: 1 / 60,
          visorFrontWorldFrame: zeroFrame,
        );
      }
      expect(zeroState.anthropometry.isCalibrated, isFalse);
      expect(zeroState.anthropometry.calibrationConfidence, 0.0);
      expect(zeroState.headHeightMeters, closeTo(1.61, 1e-4));

      // 2. High-confidence visor floor frame WITHOUT Camera 2 grounded feet updates live head height,
      //    but never auto-calibrates standing stature (feet grounding is unverified).
      final visorOnlyEngine = VrTriCameraBodyFusionEngine(initialStatureMeters: 1.72);
      late VrFullBodyKinematicState visorOnlyState;
      for (var i = 0; i < 12; i++) {
        visorOnlyState = visorOnlyEngine.update(
          dtSeconds: 0.05,
          nowMicros: (i + 1) * 50000,
          visorFrontWorldFrame: VrCameraLandmarkFrame(
            role: VrCameraStreamRole.visorFrontWorld,
            cameraOrientation: Quaternion.identity(),
            observedFloorDistanceMeters: 1.70,
            confidence: 0.95,
            timestampMicros: (i + 1) * 50000,
          ),
        );
      }
      expect(visorOnlyState.headHeightMeters, closeTo(1.70, 0.05));
      expect(visorOnlyState.anthropometry.isCalibrated, isFalse);

      // 3. Replaying the exact same frame instances or stale timestamps cannot calibrate,
      //    and mismatched camera roles or cross-camera sync skew > 250 ms are rejected.
      final replayEngine = VrTriCameraBodyFusionEngine(initialStatureMeters: 1.72);
      final joyRearOrientation = Quaternion.axisAngle(
        Vector3(1.0, 0.0, 0.0),
        -1.22,
      );
      final staticVisor = VrCameraLandmarkFrame(
        role: VrCameraStreamRole.visorFrontWorld,
        cameraOrientation: Quaternion.identity(),
        observedFloorDistanceMeters: 1.68,
        confidence: 0.95,
        timestampMicros: 100000,
      );
      final staticRear = VrCameraLandmarkFrame(
        role: VrCameraStreamRole.joystickRearFloor,
        cameraOrientation: joyRearOrientation,
        leftFootUv: Vector2(0.42, 0.52),
        rightFootUv: Vector2(0.58, 0.52),
        leftFootGrounded: true,
        rightFootGrounded: true,
        confidence: 0.95,
        timestampMicros: 100000,
      );
      late VrFullBodyKinematicState replayState;
      for (var i = 0; i < 12; i++) {
        replayState = replayEngine.update(
          dtSeconds: 0.05,
          visorFrontWorldFrame: staticVisor,
          joystickRearFloorFrame: staticRear,
        );
      }
      expect(replayState.anthropometry.isCalibrated, isFalse);

      // Wrong role passed to visorFrontWorldFrame is ignored.
      final wrongRoleEngine = VrTriCameraBodyFusionEngine(initialStatureMeters: 1.72);
      final wrongRoleState = wrongRoleEngine.update(
        dtSeconds: 0.1,
        visorFrontWorldFrame: VrCameraLandmarkFrame(
          role: VrCameraStreamRole.joystickRearFloor,
          cameraOrientation: Quaternion.identity(),
          observedFloorDistanceMeters: 1.85,
          confidence: 0.99,
        ),
      );
      expect(wrongRoleState.headHeightMeters, closeTo(1.61, 1e-4));

      // Stale timestamp (> 500 ms old relative to nowMicros) is discarded.
      final staleState = wrongRoleEngine.update(
        dtSeconds: 0.1,
        nowMicros: 2000000,
        visorFrontWorldFrame: VrCameraLandmarkFrame(
          role: VrCameraStreamRole.visorFrontWorld,
          cameraOrientation: Quaternion.identity(),
          observedFloorDistanceMeters: 1.85,
          confidence: 0.99,
          timestampMicros: 1000000,
        ),
      );
      expect(staleState.headHeightMeters, closeTo(1.61, 1e-4));
    });
  });
}
