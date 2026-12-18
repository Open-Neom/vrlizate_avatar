import 'package:sint/sint.dart';
import 'package:vrlizate_commons/vrlizate_commons.dart';

abstract final class VrAvatarTranslationConstants {
  static const String defaultPreviewSemanticLabel = 'Avatar';
  static const String title = 'Tu avatar';
  static const String appearance = 'Apariencia';
  static const String style = 'Estilo';
  static const String voiceGender = 'Voz del avatar';
  static const String systemVoice = 'Del dispositivo';
  static const String maleVoice = 'Masculina';
  static const String femaleVoice = 'Femenina';
  static const String neutralVoice = 'Neutra';
  static const String species = 'Especie';
  static const String human = 'Humano';
  static const String fox = 'Zorro';
  static const String axolotl = 'Ajolote';
  static const String sprout = 'Botánico';
  static const String headSize = 'Tamaño de cabeza';
  static const String featureSize = 'Tamaño de rasgos';
  static const String pattern = 'Patrón';
  static const String solid = 'Liso';
  static const String spots = 'Manchas';
  static const String stripes = 'Franjas';
  static const String explorer = 'Explorador';
  static const String robot = 'Robot';
  static const String orb = 'Orbe';
  static const String bodyColor = 'Color principal';
  static const String accentColor = 'Color de detalles';
  static const String skinTone = 'Tono de piel';
  static const String hairColor = 'Color de cabello';
  static const String eyeColor = 'Color de ojos';
  static const String hairStyle = 'Peinado';
  static const String facialHair = 'Barba y bigote';
  static const String eyewear = 'Lentes / Visor';
  static const String faceShape = 'Forma de rostro';
  static const String expression = 'Expresión y personalidad';
  static const String virtualHeight = 'Altura virtual';
  static const String preferences = 'Preferencias de realidad virtual';
  static const String showOwnBody = 'Mostrar mi cuerpo virtual';
  static const String showNameplates = 'Mostrar nombres de otros avatares';
  static const String proximityVoice = 'Participar en voz de proximidad';
  static const String voiceHint =
      'La plataforma conecta el audio y solicita el micrófono.';
  static const String personalSpace = 'Espacio personal';
  static const String save = 'Guardar avatar';
  static const String saving = 'Guardando…';
  static const String saved = 'Avatar guardado';
  static const String saveError =
      'No se pudo guardar. Tus cambios siguen disponibles.';

  // Universal Accessibility labels
  static const String accessibilityTitle = 'Accesibilidad universal y postura';
  static const String postureAdaptiveAutoLabel = 'Adaptativo automático';
  static const String postureSeatedWheelchairLabel =
      'Sentado / Silla de ruedas (elevación visual asistida)';
  static const String postureStandingRoomscaleLabel = 'De pie / Escala de sala';
  static const String postureOneHandedReachLabel =
      'Uso con una sola mano (alcance extendido)';
  static const String highContrastWireframeLabel =
      'Contornos de alto contraste para baja visión';
  static const String colorblindSafePaletteLabel = 'Paleta segura para daltonismo';

  static const Map<String, String> esTranslations = <String, String>{
    defaultPreviewSemanticLabel: defaultPreviewSemanticLabel,
    title: title,
    appearance: appearance,
    style: style,
    voiceGender: voiceGender,
    systemVoice: systemVoice,
    maleVoice: maleVoice,
    femaleVoice: femaleVoice,
    neutralVoice: neutralVoice,
    species: species,
    human: human,
    fox: fox,
    axolotl: axolotl,
    sprout: sprout,
    headSize: headSize,
    featureSize: featureSize,
    pattern: pattern,
    solid: solid,
    spots: spots,
    stripes: stripes,
    explorer: explorer,
    robot: robot,
    orb: orb,
    bodyColor: bodyColor,
    accentColor: accentColor,
    skinTone: skinTone,
    hairColor: hairColor,
    eyeColor: eyeColor,
    hairStyle: hairStyle,
    facialHair: facialHair,
    eyewear: eyewear,
    faceShape: faceShape,
    expression: expression,
    virtualHeight: virtualHeight,
    preferences: preferences,
    showOwnBody: showOwnBody,
    showNameplates: showNameplates,
    proximityVoice: proximityVoice,
    voiceHint: voiceHint,
    personalSpace: personalSpace,
    save: save,
    saving: saving,
    saved: saved,
    saveError: saveError,
    accessibilityTitle: accessibilityTitle,
    postureAdaptiveAutoLabel: postureAdaptiveAutoLabel,
    postureSeatedWheelchairLabel: postureSeatedWheelchairLabel,
    postureStandingRoomscaleLabel: postureStandingRoomscaleLabel,
    postureOneHandedReachLabel: postureOneHandedReachLabel,
    highContrastWireframeLabel: highContrastWireframeLabel,
    colorblindSafePaletteLabel: colorblindSafePaletteLabel,
  };

  static const Map<String, String> enTranslations = <String, String>{
    defaultPreviewSemanticLabel: 'Avatar',
    title: 'Your avatar',
    appearance: 'Appearance',
    style: 'Style',
    voiceGender: 'Avatar voice',
    systemVoice: 'Device default',
    maleVoice: 'Male',
    femaleVoice: 'Female',
    neutralVoice: 'Neutral',
    species: 'Species',
    human: 'Human',
    fox: 'Fox',
    axolotl: 'Axolotl',
    sprout: 'Botanical',
    headSize: 'Head size',
    featureSize: 'Feature size',
    pattern: 'Pattern',
    solid: 'Solid',
    spots: 'Spots',
    stripes: 'Stripes',
    explorer: 'Explorer',
    robot: 'Robot',
    orb: 'Orb',
    bodyColor: 'Primary color',
    accentColor: 'Accent color',
    skinTone: 'Skin tone',
    hairColor: 'Hair color',
    eyeColor: 'Eye color',
    hairStyle: 'Hairstyle',
    facialHair: 'Facial hair',
    eyewear: 'Eyewear',
    faceShape: 'Face shape',
    expression: 'Expression & personality',
    virtualHeight: 'Virtual height',
    preferences: 'Virtual reality preferences',
    showOwnBody: 'Show my virtual body',
    showNameplates: 'Show other avatars\' names',
    proximityVoice: 'Join proximity voice',
    voiceHint: 'The platform connects audio and requests microphone access.',
    personalSpace: 'Personal space',
    save: 'Save avatar',
    saving: 'Saving…',
    saved: 'Avatar saved',
    saveError: 'Could not save. Your changes are still preserved.',
    accessibilityTitle: 'Universal accessibility & posture',
    postureAdaptiveAutoLabel: 'Automatic adaptive',
    postureSeatedWheelchairLabel: 'Seated / Wheelchair (assisted eye elevation)',
    postureStandingRoomscaleLabel: 'Standing / Room-scale',
    postureOneHandedReachLabel: 'One-handed use (extended reach)',
    highContrastWireframeLabel: 'High-contrast outlines for low vision',
    colorblindSafePaletteLabel: 'Colorblind-safe palette',
  };

  static void registerTranslations() {
    VrTranslationRegistry.registerModule(
      moduleId: 'vrlizate_avatar',
      es: esTranslations,
      en: enTranslations,
    );
  }

  static String localized(String key) {
    registerTranslations();
    return key.tr;
  }
}
