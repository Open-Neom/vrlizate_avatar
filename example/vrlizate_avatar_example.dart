import 'package:flutter/foundation.dart';
import 'package:vrlizate_avatar/vrlizate_avatar.dart';

/// Escenario 1: Personalizar un avatar entre las 6 especies oficiales y
/// generar un código compartible `VRLZ-AV1:` entre dispositivos.
void scenarioCustomizeAndShareCode() {
  final appearance = VrAvatarPresetCatalog.defaultForSpecies(
    VrAvatarSpecies.axolotl,
  ).copyWith(
    bodyColorArgb: 0xff8258c9,
    accentColorArgb: 0xff7ef0dd,
    headScale: 1.10,
    featureScale: 1.25,
    pattern: VrAvatarPattern.spots,
  );

  final profile = VrAvatarProfile(
    profileId: 'guest_observatory_01',
    appearance: appearance,
  );

  // Codifica solo la apariencia pública (sin preferencias privadas del usuario).
  final shareCode = VrAvatarShareCodeCodec.encode(
    profile,
    includePreferences: false,
  );
  final imported = VrAvatarShareCodeCodec.decode(
    shareCode,
    overrideProfileId: 'friend_device_02',
  );

  assert(shareCode.startsWith('VRLZ-AV1:'));
  assert(imported.appearance.species == VrAvatarSpecies.axolotl);
  debugPrint(
    '[1] Avatar "${imported.appearance.species.name}" exportado (${shareCode.length} chars) '
    'e importado para "${imported.profileId}"',
  );
}

/// Escenario 2: Evaluar emotes sociales y apertura de boca reactiva a la voz.
void scenarioSocialEmotesAndLipSync() {
  final wave = VrAvatarEmoteState.evaluate(
    emote: VrAvatarEmote.wave,
    elapsedSeconds: 0.45,
  );
  final speaking = VrAvatarEmoteState.evaluate(
    emote: VrAvatarEmote.speaking,
    elapsedSeconds: 1.2,
    voiceAmplitude: 0.75,
  );

  assert(wave.rightHandHeightOffset != 0.0 || wave.leftHandHeightOffset != 0.0);
  assert(speaking.mouthOpenness > 0.0);
  debugPrint(
    '[2] Emote wave (mano=${wave.rightHandHeightOffset.toStringAsFixed(2)}) | '
    'Voz boca=${speaking.mouthOpenness.toStringAsFixed(2)}',
  );
}

/// Escenario 3: Equipar cosméticos de expedición validados y serializar JSON privado/público.
void scenarioCosmeticsAndPublicJson() {
  final base = VrAvatarPresetCatalog.appearanceForPreset(
    VrAvatarConstants.presetExplorer,
  );
  final rewarded = base.copyWith(cosmeticId: 'expedition_aurora');
  final profile = VrAvatarProfile(profileId: 'user_42', appearance: rewarded);

  final publicMap = profile.toPublicJson();
  assert(!publicMap.containsKey('preferences'));
  assert(rewarded.cosmeticId == 'expedition_aurora');
  debugPrint(
    '[3] Cosmético equipado: ${rewarded.cosmeticId} | '
    'Claves públicas exportadas: ${publicMap.keys.join(', ')}',
  );
}

void main() {
  scenarioCustomizeAndShareCode();
  scenarioSocialEmotesAndLipSync();
  scenarioCosmeticsAndPublicJson();
}
