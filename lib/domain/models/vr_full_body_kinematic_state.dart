import 'package:vector_math/vector_math.dart';

import '../../utils/enums/vr_body_posture_state.dart';
import 'vr_avatar_pose.dart';
import 'vr_user_anthropometry.dart';

/// Complete 3D full-body kinematic state solved in real time from the 3-camera
/// optical streams, dual IMUs, and ultrasonic inter-smartphone ranging.
class VrFullBodyKinematicState {
  const VrFullBodyKinematicState({
    required this.headHeightMeters,
    required this.joystickHeightMeters,
    required this.headToJoystickVerticalMeters,
    required this.headToJoystickDistanceMeters,
    required this.joystickPositionRelativeToHead,
    required this.leftFootPosition,
    required this.rightFootPosition,
    required this.locomotionVelocity,
    required this.postureState,
    required this.anthropometry,
    required this.avatarPose,
    this.stridePhaseRadians = 0.0,
    Vector3? centerOfMass,
    Vector3? extrapolatedCenterOfMass,
    Vector2? anticipatoryLeanIntent,
    this.isObservationSpikeHeld = false,
  }) : _centerOfMass = centerOfMass,
       _extrapolatedCenterOfMass = extrapolatedCenterOfMass,
       _anticipatoryLeanIntent = anticipatoryLeanIntent;

  /// Solved height of the Visor (Head) above the floor plane ($H_{\text{head}}$) in meters.
  final double headHeightMeters;

  /// Solved height of the Joystick smartphone above the floor plane ($H_{\text{joy}}$) in meters.
  final double joystickHeightMeters;

  /// Vertical separation $\Delta H_{\text{head}-\text{joy}} = H_{\text{head}} - H_{\text{joy}}$.
  final double headToJoystickVerticalMeters;

  /// Fused 3D Euclidean distance $\|\mathbf{p}_{\text{head}} - \mathbf{p}_{\text{joy}}\|$ in meters.
  final double headToJoystickDistanceMeters;

  /// 3D vector $\mathbf{p}_{\text{joy}} - \mathbf{p}_{\text{head}}$ in meters
  /// (`+X` right, `+Y` up, `-Z` forward).
  final Vector3 joystickPositionRelativeToHead;

  /// 3D position of the left foot on/above the floor relative to the body ground projection.
  final Vector3 leftFootPosition;

  /// 3D position of the right foot on/above the floor relative to the body ground projection.
  final Vector3 rightFootPosition;

  /// Inferred ground-plane walking velocity (`m/s`) from foot step cadence & swing.
  final Vector3 locomotionVelocity;

  /// Solved physical posture (`standing`, `walking`, `crouching`, `seated`, `jumping`).
  final VrBodyPostureState postureState;

  /// Calibrated user stature and biomechanical limb lengths.
  final VrUserAnthropometry anthropometry;

  /// Procedural rig pose ready to drive any 3D avatar in `vrlizate_avatar` / `vrlizate_scene`.
  final VrAvatarPose avatarPose;

  /// Continuous gait cycle phase in radians.
  final double stridePhaseRadians;

  final Vector3? _centerOfMass;
  final Vector3? _extrapolatedCenterOfMass;
  final Vector2? _anticipatoryLeanIntent;

  /// True when at least one camera channel experienced an impossible velocity
  /// jump on this frame and was held by the kinematic spike gate.
  final bool isObservationSpikeHeld;

  /// Whole-body 3D Center of Mass (`CoM`, meters) relative to the Base of
  /// Support midpoint on the floor (`+X` right, `+Y` up, `-Z` forward),
  /// weighted by Winter's segment mass fractions (`HAT = 0.678`, `arms = 0.100`,
  /// `2 x leg = 0.222`).
  Vector3 get centerOfMass =>
      _centerOfMass ?? Vector3(0.0, headHeightMeters * 0.56, 0.0);

  /// Hof (2005) ground-projected Extrapolated Center of Mass (`XCoM`, meters,
  /// `y = 0`): `p_CoM_ground + v_CoM_ground / sqrt(g / h_CoM)`. Predicts step
  /// initiation and directional lean intent `100-180 ms` before foot liftoff.
  Vector3 get extrapolatedCenterOfMass =>
      _extrapolatedCenterOfMass ?? Vector3.zero();

  /// Normalized anticipatory locomotion/lean vector (`[-1..1]`, `+x` right,
  /// `+y` forward) derived from [extrapolatedCenterOfMass] excursion over the
  /// Base of Support.
  Vector2 get anticipatoryLeanIntent =>
      _anticipatoryLeanIntent ?? Vector2.zero();
}
