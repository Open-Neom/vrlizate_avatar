import 'dart:math' as math;

import '../../utils/enums/vr_avatar_expression.dart';
import '../models/vr_avatar_pose.dart';

/// Synthesizes organic, living facial micro-expressions, blinking, eye
/// saccades, and voice-driven lip-sync compatible with both procedural 3D
/// avatar rigs and Anyone3D 5-target GPU morph heads (`smile`, `jawOpen`,
/// `blink`, `frown`, `sad`).
abstract final class VrAvatarVoiceLipSync {
  /// Computes continuous facial expression weights at [timeSeconds] for an
  /// avatar with resting [expression], optional [voiceLevel] (`0..1`),
  /// [isSpeaking] flag, gaze target offsets (`lookX`/`lookY` in `-1..1`), and
  /// per-avatar [seed] so avatars in the same room blink independently.
  static VrAvatarPose evaluate({
    required double timeSeconds,
    VrAvatarExpression expression = VrAvatarExpression.friendly,
    double voiceLevel = 0.0,
    bool isSpeaking = false,
    double targetEyeLookX = 0.0,
    double targetEyeLookY = 0.0,
    int seed = 0,
    VrAvatarPose basePose = VrAvatarPose.neutral,
  }) {
    final t = timeSeconds.isFinite ? timeSeconds : 0.0;
    final phaseOffset = (seed.abs() % 97) * 0.37;

    // 1. Base mood targets from personality expression
    final mood = VrAvatarPose.fromExpression(expression);
    final moodBreath = 0.04 * math.sin(t * 0.9 + phaseOffset);

    // 2. Natural asymmetric blink every 3.4..5.2 seconds
    final blinkPeriod = 3.4 + ((seed.abs() % 19) / 19.0) * 1.8;
    final blinkPhase = (t + phaseOffset) % blinkPeriod;
    double blink = basePose.blink;
    if (blinkPhase < 0.18) {
      // Fast eyelid drop (65ms), smooth re-open (115ms)
      final raw = blinkPhase < 0.065
          ? blinkPhase / 0.065
          : 1.0 - ((blinkPhase - 0.065) / 0.115);
      blink = math.max(blink, raw.clamp(0.0, 1.0));
    }

    // 3. Syllable-like jaw lip-sync from mic RMS or synthetic speaking cadence
    final level = voiceLevel.isFinite ? voiceLevel.clamp(0.0, 1.0) : 0.0;
    double speechJaw = 0.0;
    double speechBrow = 0.0;
    if (level > 0.02) {
      final modulation =
          0.68 +
          0.22 * math.sin(t * 17.5 + phaseOffset) +
          0.10 * math.cos(t * 29.0 + phaseOffset * 1.7);
      speechJaw = (level * modulation * 0.92).clamp(0.0, 1.0);
      speechBrow = (level * 0.24).clamp(0.0, 0.30);
    } else if (isSpeaking) {
      // Multi-harmonic cadence resembling Spanish/English syllable bursts
      final burst =
          0.5 +
          0.5 * math.sin(t * 3.1 + phaseOffset) * math.cos(t * 1.3 + phaseOffset);
      final syllable =
          (0.5 + 0.5 * math.sin(t * 14.2 + phaseOffset * 2.1)) *
          (0.55 + 0.45 * math.sin(t * 23.7 + phaseOffset));
      speechJaw = (burst * syllable * 0.78).clamp(0.0, 0.85);
      speechBrow = (burst * 0.20).clamp(0.0, 0.25);
    }

    // 4. Organic eye saccades (small natural fixations every ~2.4s)
    final saccadeInterval = 2.1 + ((seed.abs() % 11) / 11.0) * 1.5;
    final saccadeStep = ((t + phaseOffset) / saccadeInterval).floor();
    final saccadeLocal = ((t + phaseOffset) % saccadeInterval) / saccadeInterval;
    // Smooth step transition during the first 12% of each fixation
    final saccadeBlend = (saccadeLocal / 0.12).clamp(0.0, 1.0);
    final smoothSaccade = saccadeBlend * saccadeBlend * (3 - 2 * saccadeBlend);

    double pseudo(int step, int salt) {
      final h = math.sin((step * 12.9898 + salt * 78.233 + seed * 1.7) * 43758.5453);
      return h - h.floorToDouble(); // 0..1
    }

    final prevX = (pseudo(saccadeStep - 1, 1) * 2.0 - 1.0) * 0.28;
    final nextX = (pseudo(saccadeStep, 1) * 2.0 - 1.0) * 0.28;
    final prevY = (pseudo(saccadeStep - 1, 2) * 2.0 - 1.0) * 0.14;
    final nextY = (pseudo(saccadeStep, 2) * 2.0 - 1.0) * 0.14;

    final lookX = (targetEyeLookX + prevX + (nextX - prevX) * smoothSaccade)
        .clamp(-1.0, 1.0);
    final lookY = (targetEyeLookY + prevY + (nextY - prevY) * smoothSaccade)
        .clamp(-1.0, 1.0);

    final smile = math.max(
      basePose.smile,
      (mood.smile + moodBreath).clamp(0.0, 1.0),
    );
    final jawOpen = math.max(
      basePose.jawOpen,
      math.max(mood.jawOpen, speechJaw),
    ).clamp(0.0, 1.0);
    final frown = math.max(basePose.frown, mood.frown).clamp(0.0, 1.0);
    final sad = math.max(basePose.sad, mood.sad).clamp(0.0, 1.0);
    final browRaise = (basePose.browRaise + mood.browRaise + speechBrow)
        .clamp(-1.0, 1.0);

    return basePose.copyWith(
      blink: blink.clamp(0.0, 1.0),
      smile: smile,
      jawOpen: jawOpen,
      frown: frown,
      sad: sad,
      browRaise: browRaise,
      eyeLookX: lookX,
      eyeLookY: lookY,
    );
  }
}
