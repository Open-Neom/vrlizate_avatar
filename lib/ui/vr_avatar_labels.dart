import '../utils/constants/vr_avatar_translation_constants.dart';
import '../utils/enums/vr_avatar_expression.dart';
import '../utils/enums/vr_avatar_eyewear.dart';
import '../utils/enums/vr_avatar_face_shape.dart';
import '../utils/enums/vr_avatar_facial_hair.dart';
import '../utils/enums/vr_avatar_hair_style.dart';
import '../utils/enums/vr_avatar_pattern.dart';
import '../utils/enums/vr_avatar_species.dart';
import '../utils/enums/vr_avatar_style.dart';
import '../utils/enums/vr_avatar_voice_gender.dart';

/// Host-injected strings: use the existing SINT translation service if desired.
class VrAvatarLabels {
  const VrAvatarLabels({
    this.title = VrAvatarTranslationConstants.title,
    this.appearance = VrAvatarTranslationConstants.appearance,
    this.style = VrAvatarTranslationConstants.style,
    this.voiceGender = VrAvatarTranslationConstants.voiceGender,
    this.systemVoice = VrAvatarTranslationConstants.systemVoice,
    this.maleVoice = VrAvatarTranslationConstants.maleVoice,
    this.femaleVoice = VrAvatarTranslationConstants.femaleVoice,
    this.neutralVoice = VrAvatarTranslationConstants.neutralVoice,
    this.species = VrAvatarTranslationConstants.species,
    this.human = VrAvatarTranslationConstants.human,
    this.fox = VrAvatarTranslationConstants.fox,
    this.axolotl = VrAvatarTranslationConstants.axolotl,
    this.sprout = VrAvatarTranslationConstants.sprout,
    this.headSize = VrAvatarTranslationConstants.headSize,
    this.featureSize = VrAvatarTranslationConstants.featureSize,
    this.pattern = VrAvatarTranslationConstants.pattern,
    this.solid = VrAvatarTranslationConstants.solid,
    this.spots = VrAvatarTranslationConstants.spots,
    this.stripes = VrAvatarTranslationConstants.stripes,
    this.explorer = VrAvatarTranslationConstants.explorer,
    this.robot = VrAvatarTranslationConstants.robot,
    this.orb = VrAvatarTranslationConstants.orb,
    this.bodyColor = VrAvatarTranslationConstants.bodyColor,
    this.accentColor = VrAvatarTranslationConstants.accentColor,
    this.skinTone = VrAvatarTranslationConstants.skinTone,
    this.hairColor = VrAvatarTranslationConstants.hairColor,
    this.eyeColor = VrAvatarTranslationConstants.eyeColor,
    this.hairStyle = VrAvatarTranslationConstants.hairStyle,
    this.facialHair = VrAvatarTranslationConstants.facialHair,
    this.eyewear = VrAvatarTranslationConstants.eyewear,
    this.faceShape = VrAvatarTranslationConstants.faceShape,
    this.expression = VrAvatarTranslationConstants.expression,
    this.virtualHeight = VrAvatarTranslationConstants.virtualHeight,
    this.preferences = VrAvatarTranslationConstants.preferences,
    this.showOwnBody = VrAvatarTranslationConstants.showOwnBody,
    this.showNameplates = VrAvatarTranslationConstants.showNameplates,
    this.proximityVoice = VrAvatarTranslationConstants.proximityVoice,
    this.voiceHint = VrAvatarTranslationConstants.voiceHint,
    this.personalSpace = VrAvatarTranslationConstants.personalSpace,
    this.save = VrAvatarTranslationConstants.save,
    this.saving = VrAvatarTranslationConstants.saving,
    this.saved = VrAvatarTranslationConstants.saved,
    this.saveError = VrAvatarTranslationConstants.saveError,
  });

  final String title;
  final String appearance;
  final String style;
  final String voiceGender;
  final String systemVoice;
  final String maleVoice;
  final String femaleVoice;
  final String neutralVoice;
  final String species;
  final String human;
  final String fox;
  final String axolotl;
  final String sprout;
  final String headSize;
  final String featureSize;
  final String pattern;
  final String solid;
  final String spots;
  final String stripes;
  final String explorer;
  final String robot;
  final String orb;
  final String bodyColor;
  final String accentColor;
  final String skinTone;
  final String hairColor;
  final String eyeColor;
  final String hairStyle;
  final String facialHair;
  final String eyewear;
  final String faceShape;
  final String expression;
  final String virtualHeight;
  final String preferences;
  final String showOwnBody;
  final String showNameplates;
  final String proximityVoice;
  final String voiceHint;
  final String personalSpace;
  final String save;
  final String saving;
  final String saved;
  final String saveError;

  String voiceGenderName(VrAvatarVoiceGender value) => switch (value) {
    VrAvatarVoiceGender.system => systemVoice,
    VrAvatarVoiceGender.male => maleVoice,
    VrAvatarVoiceGender.female => femaleVoice,
    VrAvatarVoiceGender.neutral => neutralVoice,
  };

  String speciesName(VrAvatarSpecies value) => switch (value) {
    VrAvatarSpecies.human => human,
    VrAvatarSpecies.robot => robot,
    VrAvatarSpecies.orb => orb,
    VrAvatarSpecies.fox => fox,
    VrAvatarSpecies.axolotl => axolotl,
    VrAvatarSpecies.sprout => sprout,
  };

  String patternName(VrAvatarPattern value) => switch (value) {
    VrAvatarPattern.solid => solid,
    VrAvatarPattern.spots => spots,
    VrAvatarPattern.stripes => stripes,
  };

  String styleName(VrAvatarStyle value) => switch (value) {
    VrAvatarStyle.explorer => explorer,
    VrAvatarStyle.robot => robot,
    VrAvatarStyle.orb => orb,
  };

  String hairStyleName(VrAvatarHairStyle value) => switch (value) {
    VrAvatarHairStyle.classic => 'Clásico',
    VrAvatarHairStyle.shortFade => 'Corto degradado',
    VrAvatarHairStyle.curly => 'Rizado',
    VrAvatarHairStyle.ponytail => 'Coleta',
    VrAvatarHairStyle.longWave => 'Largo ondulado',
    VrAvatarHairStyle.mohawk => 'Cresta urbana',
    VrAvatarHairStyle.bob => 'Bob moderno',
    VrAvatarHairStyle.afro => 'Afro',
    VrAvatarHairStyle.bald => 'Rapado / Sin cabello',
  };

  String facialHairName(VrAvatarFacialHair value) => switch (value) {
    VrAvatarFacialHair.none => 'Sin barba',
    VrAvatarFacialHair.stubble => 'Barba ligera',
    VrAvatarFacialHair.goatee => 'Candado',
    VrAvatarFacialHair.fullBeard => 'Barba completa',
    VrAvatarFacialHair.mustache => 'Bigote',
  };

  String eyewearName(VrAvatarEyewear value) => switch (value) {
    VrAvatarEyewear.none => 'Sin lentes',
    VrAvatarEyewear.roundGlasses => 'Lentes redondos',
    VrAvatarEyewear.visorShades => 'Gafas oscuras',
    VrAvatarEyewear.cyberGoggles => 'Visor Cyber VR',
  };

  String faceShapeName(VrAvatarFaceShape value) => switch (value) {
    VrAvatarFaceShape.balanced => 'Equilibrado',
    VrAvatarFaceShape.oval => 'Ovalado',
    VrAvatarFaceShape.angular => 'Angular',
    VrAvatarFaceShape.round => 'Redondo',
    VrAvatarFaceShape.heart => 'Corazón',
  };

  String expressionName(VrAvatarExpression value) => switch (value) {
    VrAvatarExpression.friendly => 'Amistoso',
    VrAvatarExpression.curious => 'Curioso',
    VrAvatarExpression.focused => 'Enfocado',
    VrAvatarExpression.cheerful => 'Alegre',
    VrAvatarExpression.calm => 'Sereno',
    VrAvatarExpression.surprised => 'Sorprendido',
  };
}
