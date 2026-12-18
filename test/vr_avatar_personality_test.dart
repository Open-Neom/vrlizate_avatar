import 'package:flutter_test/flutter_test.dart';
import 'package:vrlizate_avatar/vrlizate_avatar.dart';

void main() {
  group('VrAvatarAppearance personality & facial traits', () {
    test('defaults omit optional facial keys to stay backwards compatible', () {
      final base = VrAvatarAppearance();
      final json = base.toJson();

      expect(json.containsKey(VrAvatarConstants.keySkinToneArgb), isFalse);
      expect(json.containsKey(VrAvatarConstants.keyHairStyle), isFalse);
      expect(json.containsKey(VrAvatarConstants.keyFacialHair), isFalse);
      expect(json.containsKey(VrAvatarConstants.keyEyewear), isFalse);
      expect(json.containsKey(VrAvatarConstants.keyExpression), isFalse);
      expect(VrAvatarAppearance.fromJson(json), base);
    });

    test('round-trips full facial traits via JSON and VRLZ-AV1 share code', () {
      final custom = VrAvatarAppearance(
        species: VrAvatarSpecies.human,
        skinToneArgb: VrAvatarAppearance.skinTonePalette[4],
        hairColorArgb: VrAvatarAppearance.hairColorPalette[6],
        eyeColorArgb: VrAvatarAppearance.eyeColorPalette[2],
        hairStyle: VrAvatarHairStyle.ponytail,
        facialHair: VrAvatarFacialHair.goatee,
        eyewear: VrAvatarEyewear.cyberGoggles,
        faceShape: VrAvatarFaceShape.angular,
        expression: VrAvatarExpression.cheerful,
        jawWidth: 1.12,
        noseScale: 0.92,
        browTilt: 0.35,
      );

      final profile = VrAvatarProfile(
        profileId: 'user-personality',
        appearance: custom,
      );
      final code = VrAvatarShareCodeCodec.encode(profile);
      final decoded = VrAvatarShareCodeCodec.decode(code);

      expect(decoded.appearance, custom);
      expect(decoded.appearance.hairStyle, VrAvatarHairStyle.ponytail);
      expect(decoded.appearance.facialHair, VrAvatarFacialHair.goatee);
      expect(decoded.appearance.eyewear, VrAvatarEyewear.cyberGoggles);
      expect(decoded.appearance.faceShape, VrAvatarFaceShape.angular);
      expect(decoded.appearance.expression, VrAvatarExpression.cheerful);
      expect(decoded.appearance.jawWidth, closeTo(1.12, 1e-6));
      expect(decoded.appearance.noseScale, closeTo(0.92, 1e-6));
      expect(decoded.appearance.browTilt, closeTo(0.35, 1e-6));
    });

    test('rejects out-of-range jawWidth, noseScale, and browTilt', () {
      expect(
        () => VrAvatarAppearance(jawWidth: 1.8),
        throwsArgumentError,
      );
      expect(
        () => VrAvatarAppearance(noseScale: 0.2),
        throwsArgumentError,
      );
      expect(
        () => VrAvatarAppearance(browTilt: 1.5),
        throwsArgumentError,
      );
    });
  });

  group('VrAvatarPose & VrAvatarVoiceLipSync — Anyone3D 5 morph channels', () {
    test('maps every VrAvatarExpression to valid 5-target morph weights', () {
      for (final expr in VrAvatarExpression.values) {
        final pose = VrAvatarPose.fromExpression(expr);
        expect(pose.morphWeights, hasLength(5));
        for (final w in pose.morphWeights) {
          expect(w, inInclusiveRange(0.0, 1.0));
        }
      }
      expect(
        VrAvatarPose.fromExpression(VrAvatarExpression.cheerful).smile,
        greaterThan(0.7),
      );
      expect(
        VrAvatarPose.fromExpression(VrAvatarExpression.surprised).jawOpen,
        greaterThan(0.5),
      );
      expect(
        VrAvatarPose.fromExpression(VrAvatarExpression.focused).frown,
        greaterThan(0.2),
      );
    });

    test('synthesizes voice lip-sync jawOpen, periodic blink, and organic eye saccades', () {
      final silent = VrAvatarVoiceLipSync.evaluate(
        timeSeconds: 1.25,
        expression: VrAvatarExpression.friendly,
        voiceLevel: 0.0,
        seed: 7,
      );
      final speaking = VrAvatarVoiceLipSync.evaluate(
        timeSeconds: 1.25,
        expression: VrAvatarExpression.friendly,
        voiceLevel: 0.85,
        isSpeaking: true,
        seed: 7,
      );

      expect(speaking.jawOpen, greaterThan(silent.jawOpen + 0.25));
      expect(speaking.browRaise, greaterThan(silent.browRaise));
      expect(speaking.eyeLookX, inInclusiveRange(-1.0, 1.0));
      expect(speaking.eyeLookY, inInclusiveRange(-1.0, 1.0));

      double maxSpeechJaw = 0.0;
      for (var ms = 0; ms <= 400; ms += 20) {
        final s = VrAvatarVoiceLipSync.evaluate(
          timeSeconds: 1.0 + ms / 1000.0,
          voiceLevel: 0.85,
          isSpeaking: true,
          seed: 7,
        );
        if (s.jawOpen > maxSpeechJaw) maxSpeechJaw = s.jawOpen;
      }
      expect(maxSpeechJaw, greaterThan(0.55));

      // Verify a full 6-second sweep produces at least one complete blink peak.
      double maxBlink = 0.0;
      for (var ms = 0; ms <= 6000; ms += 25) {
        final p = VrAvatarVoiceLipSync.evaluate(
          timeSeconds: ms / 1000.0,
          seed: 3,
        );
        if (p.blink > maxBlink) maxBlink = p.blink;
      }
      expect(maxBlink, greaterThan(0.7));
    });
  });
}
