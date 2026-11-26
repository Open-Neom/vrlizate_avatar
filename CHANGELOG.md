# Changelog

## 1.0.0 - 2026-11-25

- Add avatar voice gender profile (`VrAvatarVoiceProfile`) and editor selection for localized TTS synthesis.
- Require camera role validation, landmark confidence (`>= 0.25`), camera-2 grounded-feet verification, monotonic timestamp freshness/cross-camera sync, and multi-sample anti-replay gating (`minCalibrationRequiredSamples = 3`) in experimental `VrTriCameraBodyFusionEngine` (`A08`).
- Promoted `vrlizate_avatar` to stable `1.0.0` following the Open Neom modular directory architecture (`lib/utils/constants/`, `lib/utils/enums/`, `lib/domain/models/`, `lib/domain/services/`, `lib/ui/`).
- Added Tri-Camera + Ultrasonic ToF Body Pose & Anthropometry Fusion Engine (`VrTriCameraBodyFusionEngine`, `VrUltrasonicTofSolver`, `VrUserAnthropometry`, `VrCameraLandmarkFrame`, `VrFusedBodyKinematics`) combining Visor Front Camera, Joystick Rear Camera (floor & feet), Joystick Front Camera (hands, torso & visor), and 20 kHz Ultrasonic ToF distance ($d_{VJ}$).
- Added `VrAccessibilityPostureMode` (`adaptiveAuto`, `seatedWheelchair`, `standingRoomscale`, `oneHandedReach`) and `VrAccessibilityProfile` with eye-height and reach compensation for universal accessibility.
- Split all multi-declaration files into single-declaration files while keeping `lib/src/**` barrel re-exports for backward compatibility.
- Centralized all UI strings and keys into `VrAvatarConstants` and `VrAvatarTranslationConstants`.
- Added `VrAvatarEmote` (`neutral`, `wave`, `nod`, `cheer`, `point`, `speaking`) and `VrAvatarEmoteState` for animated head/hand pose offsets and voice-amplitude mouth openness.
- Added `VrAvatarPresetCatalog` with curated appearances across all built-in species (`human`, `robot`, `orb`, `fox`, `axolotl`, `sprout`).
- Added `VrAvatarShareCodeCodec` to encode and decode `VrAvatarProfile` and `VrAvatarAppearance` into compact `VRLZ-AV1:` base64url share codes.

## 0.1.0

- Added `VrAvatarPose` (walk, seated, wave, blink, head look/nod/tilt, smooth `lerp`) and `VrShoulderKinematics` (abduction-first ordering and clavicle lift/forward shift).
- Added validated avatar appearance and private VR preference models.
- Added host-owned editor, appearance preview and injectable labels.
- Kept identity, persistence, authentication, rendering and microphone activation in the host.
