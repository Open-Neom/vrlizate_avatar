import 'package:flutter/foundation.dart';

import '../../utils/constants/vr_avatar_constants.dart';
import '../../utils/enums/vr_avatar_expression.dart';
import '../../utils/enums/vr_avatar_eyewear.dart';
import '../../utils/enums/vr_avatar_face_shape.dart';
import '../../utils/enums/vr_avatar_facial_hair.dart';
import '../../utils/enums/vr_avatar_hair_style.dart';
import '../../utils/enums/vr_avatar_pattern.dart';
import '../../utils/enums/vr_avatar_species.dart';
import '../../utils/enums/vr_avatar_style.dart';
import '../../utils/enums/vr_avatar_voice_gender.dart';
import 'vr_avatar_cosmetic.dart';

/// Public avatar presentation. Height describes virtual scale.
///
/// Shapes and materials belong to each renderer. These immutable parameters
/// describe identity without coupling persistence to bones, URLs or a GPU.
@immutable
class VrAvatarAppearance {
  VrAvatarAppearance({
    VrAvatarStyle? style,
    VrAvatarSpecies? species,
    this.bodyColorArgb = 0xff3978c6,
    this.accentColorArgb = 0xff7ef0dd,
    this.heightMeters = 1.7,
    this.headScale = 1,
    this.featureScale = 1,
    this.pattern = VrAvatarPattern.solid,
    this.voiceGender = VrAvatarVoiceGender.system,
    this.cosmeticId,
    this.skinToneArgb = defaultSkinToneArgb,
    this.hairColorArgb = defaultHairColorArgb,
    this.eyeColorArgb = defaultEyeColorArgb,
    this.hairStyle = VrAvatarHairStyle.classic,
    this.facialHair = VrAvatarFacialHair.none,
    this.eyewear = VrAvatarEyewear.none,
    this.faceShape = VrAvatarFaceShape.balanced,
    this.expression = VrAvatarExpression.friendly,
    this.jawWidth = 1.0,
    this.noseScale = 1.0,
    this.browTilt = 0.0,
  }) : species = species ?? _speciesForStyle(style ?? VrAvatarStyle.explorer) {
    if (style != null && style != this.style) {
      throw ArgumentError.value(
        style,
        VrAvatarConstants.keyStyle,
        VrAvatarConstants.errConflictingSpecies,
      );
    }
    _opaqueColor(bodyColorArgb, VrAvatarConstants.keyBodyColorArgb);
    _opaqueColor(accentColorArgb, VrAvatarConstants.keyAccentColorArgb);
    _opaqueColor(skinToneArgb, VrAvatarConstants.keySkinToneArgb);
    _opaqueColor(hairColorArgb, VrAvatarConstants.keyHairColorArgb);
    _opaqueColor(eyeColorArgb, VrAvatarConstants.keyEyeColorArgb);
    if (cosmeticId != null && !VrAvatarCosmeticCatalog.isKnown(cosmeticId!)) {
      throw ArgumentError.value(
        cosmeticId,
        'cosmeticId',
        'Unknown avatar cosmetic.',
      );
    }
    _range(
      heightMeters,
      VrAvatarConstants.keyHeightMeters,
      minHeightMeters,
      maxHeightMeters,
    );
    _range(
      headScale,
      VrAvatarConstants.keyHeadScale,
      minHeadScale,
      maxHeadScale,
    );
    _range(
      featureScale,
      VrAvatarConstants.keyFeatureScale,
      minFeatureScale,
      maxFeatureScale,
    );
    _range(
      jawWidth,
      VrAvatarConstants.keyJawWidth,
      minJawWidth,
      maxJawWidth,
    );
    _range(
      noseScale,
      VrAvatarConstants.keyNoseScale,
      minNoseScale,
      maxNoseScale,
    );
    _range(
      browTilt,
      VrAvatarConstants.keyBrowTilt,
      minBrowTilt,
      maxBrowTilt,
    );
  }

  static const double minHeightMeters = 1.0;
  static const double maxHeightMeters = 2.2;
  static const double minHeadScale = .8;
  static const double maxHeadScale = 1.25;
  static const double minFeatureScale = .6;
  static const double maxFeatureScale = 1.4;
  static const double minJawWidth = .75;
  static const double maxJawWidth = 1.25;
  static const double minNoseScale = .75;
  static const double maxNoseScale = 1.3;
  static const double minBrowTilt = -1.0;
  static const double maxBrowTilt = 1.0;

  static const int defaultSkinToneArgb = 0xffe0a982;
  static const int defaultHairColorArgb = 0xff2b221e;
  static const int defaultEyeColorArgb = 0xff2e6ca4;

  static const List<int> palette = <int>[
    0xff3978c6,
    0xff8258c9,
    0xffcc704d,
    0xff289b85,
    0xffd2ad45,
    0xff66869a,
  ];

  static const List<int> skinTonePalette = <int>[
    0xfff6d7c3,
    0xffeec2a2,
    0xffe0a982,
    0xffc98b63,
    0xffaa6e48,
    0xff8c5332,
    0xff693b22,
    0xff472718,
  ];

  static const List<int> hairColorPalette = <int>[
    0xff1e1b1a,
    0xff2b221e,
    0xff6e4327,
    0xffc89b54,
    0xffb83b2a,
    0xffd9dee6,
    0xff22d3ee,
    0xff9333ea,
  ];

  static const List<int> eyeColorPalette = <int>[
    0xff3b2820,
    0xff2e6ca4,
    0xff2f855a,
    0xff977438,
    0xff64748b,
    0xff00e5ff,
  ];

  final VrAvatarSpecies species;
  final int bodyColorArgb;
  final int accentColorArgb;
  final double heightMeters;

  /// Relative head size. For an orb this changes its visible inner core.
  final double headScale;

  /// Relative size of ears, gills, leaves, antenna or orbital fins by species.
  final double featureScale;
  final VrAvatarPattern pattern;

  /// Voice requested when this character speaks synthesized text.
  final VrAvatarVoiceGender voiceGender;

  /// One equipped built-in accessory. Availability is enforced by the host;
  /// importing a profile or sharing this string never grants a reward.
  final String? cosmeticId;

  /// Skin color used for humanoid faces/hands (independent from outfit [bodyColorArgb]).
  final int skinToneArgb;

  /// Hair and facial-hair base color.
  final int hairColorArgb;

  /// Iris color used for expressive eyes.
  final int eyeColorArgb;

  /// Hair silhouette style.
  final VrAvatarHairStyle hairStyle;

  /// Beard/mustache style.
  final VrAvatarFacialHair facialHair;

  /// Glasses, visor shades, or cyber goggles.
  final VrAvatarEyewear eyewear;

  /// Cranial and jawline silhouette preset.
  final VrAvatarFaceShape faceShape;

  /// Resting facial expression & personality mood.
  final VrAvatarExpression expression;

  /// Relative lower-jaw width (`0.75..1.25`) for stylized facial sculpting & Anyone3D RBF fit.
  final double jawWidth;

  /// Relative nose prominence (`0.75..1.30`).
  final double noseScale;

  /// Resting brow tilt (`-1.0` earnest/intense to `+1.0` open/curious).
  final double browTilt;

  /// Lossy compatibility projection for hosts that only know the old styles.
  VrAvatarStyle get style => switch (species) {
    VrAvatarSpecies.robot => VrAvatarStyle.robot,
    VrAvatarSpecies.orb => VrAvatarStyle.orb,
    _ => VrAvatarStyle.explorer,
  };

  VrAvatarAppearance copyWith({
    VrAvatarStyle? style,
    VrAvatarSpecies? species,
    int? bodyColorArgb,
    int? accentColorArgb,
    double? heightMeters,
    double? headScale,
    double? featureScale,
    VrAvatarPattern? pattern,
    VrAvatarVoiceGender? voiceGender,
    String? cosmeticId,
    bool clearCosmetic = false,
    int? skinToneArgb,
    int? hairColorArgb,
    int? eyeColorArgb,
    VrAvatarHairStyle? hairStyle,
    VrAvatarFacialHair? facialHair,
    VrAvatarEyewear? eyewear,
    VrAvatarFaceShape? faceShape,
    VrAvatarExpression? expression,
    double? jawWidth,
    double? noseScale,
    double? browTilt,
  }) => VrAvatarAppearance(
    style: style,
    species: species ?? (style == null ? this.species : null),
    bodyColorArgb: bodyColorArgb ?? this.bodyColorArgb,
    accentColorArgb: accentColorArgb ?? this.accentColorArgb,
    heightMeters: heightMeters ?? this.heightMeters,
    headScale: headScale ?? this.headScale,
    featureScale: featureScale ?? this.featureScale,
    pattern: pattern ?? this.pattern,
    voiceGender: voiceGender ?? this.voiceGender,
    cosmeticId: clearCosmetic ? null : cosmeticId ?? this.cosmeticId,
    skinToneArgb: skinToneArgb ?? this.skinToneArgb,
    hairColorArgb: hairColorArgb ?? this.hairColorArgb,
    eyeColorArgb: eyeColorArgb ?? this.eyeColorArgb,
    hairStyle: hairStyle ?? this.hairStyle,
    facialHair: facialHair ?? this.facialHair,
    eyewear: eyewear ?? this.eyewear,
    faceShape: faceShape ?? this.faceShape,
    expression: expression ?? this.expression,
    jawWidth: jawWidth ?? this.jawWidth,
    noseScale: noseScale ?? this.noseScale,
    browTilt: browTilt ?? this.browTilt,
  );

  Map<String, dynamic> toJson() => {
    VrAvatarConstants.keyStyle: style.name,
    VrAvatarConstants.keySpecies: species.name,
    VrAvatarConstants.keyBodyColorArgb: bodyColorArgb,
    VrAvatarConstants.keyAccentColorArgb: accentColorArgb,
    VrAvatarConstants.keyHeightMeters: heightMeters,
    VrAvatarConstants.keyHeadScale: headScale,
    VrAvatarConstants.keyFeatureScale: featureScale,
    VrAvatarConstants.keyPattern: pattern.name,
    if (voiceGender != VrAvatarVoiceGender.system)
      VrAvatarConstants.keyVoiceGender: voiceGender.name,
    if (cosmeticId != null) 'cosmeticId': cosmeticId,
    if (skinToneArgb != defaultSkinToneArgb)
      VrAvatarConstants.keySkinToneArgb: skinToneArgb,
    if (hairColorArgb != defaultHairColorArgb)
      VrAvatarConstants.keyHairColorArgb: hairColorArgb,
    if (eyeColorArgb != defaultEyeColorArgb)
      VrAvatarConstants.keyEyeColorArgb: eyeColorArgb,
    if (hairStyle != VrAvatarHairStyle.classic)
      VrAvatarConstants.keyHairStyle: hairStyle.name,
    if (facialHair != VrAvatarFacialHair.none)
      VrAvatarConstants.keyFacialHair: facialHair.name,
    if (eyewear != VrAvatarEyewear.none)
      VrAvatarConstants.keyEyewear: eyewear.name,
    if (faceShape != VrAvatarFaceShape.balanced)
      VrAvatarConstants.keyFaceShape: faceShape.name,
    if (expression != VrAvatarExpression.friendly)
      VrAvatarConstants.keyExpression: expression.name,
    if (jawWidth != 1.0) VrAvatarConstants.keyJawWidth: jawWidth,
    if (noseScale != 1.0) VrAvatarConstants.keyNoseScale: noseScale,
    if (browTilt != 0.0) VrAvatarConstants.keyBrowTilt: browTilt,
  };

  factory VrAvatarAppearance.fromJson(Map<String, dynamic> json) {
    final style = _readEnum(
      json,
      VrAvatarConstants.keyStyle,
      VrAvatarStyle.values,
    );
    try {
      final cosmetic = json['cosmeticId'];
      if (json.containsKey('cosmeticId') && cosmetic is! String) {
        throw const FormatException('Avatar cosmeticId must be a string.');
      }
      return VrAvatarAppearance(
        style: style,
        species: json.containsKey(VrAvatarConstants.keySpecies)
            ? _readEnum(
                json,
                VrAvatarConstants.keySpecies,
                VrAvatarSpecies.values,
              )
            : null,
        bodyColorArgb: _readInt(json, VrAvatarConstants.keyBodyColorArgb),
        accentColorArgb: _readInt(json, VrAvatarConstants.keyAccentColorArgb),
        heightMeters: _readDouble(json, VrAvatarConstants.keyHeightMeters),
        headScale: json.containsKey(VrAvatarConstants.keyHeadScale)
            ? _readDouble(json, VrAvatarConstants.keyHeadScale)
            : 1,
        featureScale: json.containsKey(VrAvatarConstants.keyFeatureScale)
            ? _readDouble(json, VrAvatarConstants.keyFeatureScale)
            : 1,
        pattern: json.containsKey(VrAvatarConstants.keyPattern)
            ? _readEnum(
                json,
                VrAvatarConstants.keyPattern,
                VrAvatarPattern.values,
              )
            : VrAvatarPattern.solid,
        voiceGender: json.containsKey(VrAvatarConstants.keyVoiceGender)
            ? _readEnum(
                json,
                VrAvatarConstants.keyVoiceGender,
                VrAvatarVoiceGender.values,
              )
            : VrAvatarVoiceGender.system,
        cosmeticId: cosmetic as String?,
        skinToneArgb: json.containsKey(VrAvatarConstants.keySkinToneArgb)
            ? _readInt(json, VrAvatarConstants.keySkinToneArgb)
            : defaultSkinToneArgb,
        hairColorArgb: json.containsKey(VrAvatarConstants.keyHairColorArgb)
            ? _readInt(json, VrAvatarConstants.keyHairColorArgb)
            : defaultHairColorArgb,
        eyeColorArgb: json.containsKey(VrAvatarConstants.keyEyeColorArgb)
            ? _readInt(json, VrAvatarConstants.keyEyeColorArgb)
            : defaultEyeColorArgb,
        hairStyle: json.containsKey(VrAvatarConstants.keyHairStyle)
            ? _readEnum(
                json,
                VrAvatarConstants.keyHairStyle,
                VrAvatarHairStyle.values,
              )
            : VrAvatarHairStyle.classic,
        facialHair: json.containsKey(VrAvatarConstants.keyFacialHair)
            ? _readEnum(
                json,
                VrAvatarConstants.keyFacialHair,
                VrAvatarFacialHair.values,
              )
            : VrAvatarFacialHair.none,
        eyewear: json.containsKey(VrAvatarConstants.keyEyewear)
            ? _readEnum(
                json,
                VrAvatarConstants.keyEyewear,
                VrAvatarEyewear.values,
              )
            : VrAvatarEyewear.none,
        faceShape: json.containsKey(VrAvatarConstants.keyFaceShape)
            ? _readEnum(
                json,
                VrAvatarConstants.keyFaceShape,
                VrAvatarFaceShape.values,
              )
            : VrAvatarFaceShape.balanced,
        expression: json.containsKey(VrAvatarConstants.keyExpression)
            ? _readEnum(
                json,
                VrAvatarConstants.keyExpression,
                VrAvatarExpression.values,
              )
            : VrAvatarExpression.friendly,
        jawWidth: json.containsKey(VrAvatarConstants.keyJawWidth)
            ? _readDouble(json, VrAvatarConstants.keyJawWidth)
            : 1.0,
        noseScale: json.containsKey(VrAvatarConstants.keyNoseScale)
            ? _readDouble(json, VrAvatarConstants.keyNoseScale)
            : 1.0,
        browTilt: json.containsKey(VrAvatarConstants.keyBrowTilt)
            ? _readDouble(json, VrAvatarConstants.keyBrowTilt)
            : 0.0,
      );
    } on ArgumentError catch (error) {
      throw FormatException(
        '${VrAvatarConstants.errInvalidAppearancePrefix}${error.name}${VrAvatarConstants.period}',
      );
    }
  }

  @override
  bool operator ==(Object other) =>
      other is VrAvatarAppearance &&
      other.species == species &&
      other.bodyColorArgb == bodyColorArgb &&
      other.accentColorArgb == accentColorArgb &&
      other.heightMeters == heightMeters &&
      other.headScale == headScale &&
      other.featureScale == featureScale &&
      other.pattern == pattern &&
      other.voiceGender == voiceGender &&
      other.cosmeticId == cosmeticId &&
      other.skinToneArgb == skinToneArgb &&
      other.hairColorArgb == hairColorArgb &&
      other.eyeColorArgb == eyeColorArgb &&
      other.hairStyle == hairStyle &&
      other.facialHair == facialHair &&
      other.eyewear == eyewear &&
      other.faceShape == faceShape &&
      other.expression == expression &&
      other.jawWidth == jawWidth &&
      other.noseScale == noseScale &&
      other.browTilt == browTilt;

  @override
  int get hashCode => Object.hashAll([
    species,
    bodyColorArgb,
    accentColorArgb,
    heightMeters,
    headScale,
    featureScale,
    pattern,
    voiceGender,
    cosmeticId,
    skinToneArgb,
    hairColorArgb,
    eyeColorArgb,
    hairStyle,
    facialHair,
    eyewear,
    faceShape,
    expression,
    jawWidth,
    noseScale,
    browTilt,
  ]);
}

VrAvatarSpecies _speciesForStyle(VrAvatarStyle style) => switch (style) {
  VrAvatarStyle.explorer => VrAvatarSpecies.human,
  VrAvatarStyle.robot => VrAvatarSpecies.robot,
  VrAvatarStyle.orb => VrAvatarSpecies.orb,
};

T _readEnum<T extends Enum>(
  Map<String, dynamic> json,
  String key,
  List<T> values,
) {
  final matches = values.where((value) => value.name == json[key]);
  if (matches.length != 1) {
    throw FormatException(
      '${VrAvatarConstants.errUnknownAvatarPrefix}$key${VrAvatarConstants.period}',
    );
  }
  return matches.single;
}

void _range(double value, String name, double min, double max) {
  if (!value.isFinite || value < min || value > max) {
    throw ArgumentError.value(
      value,
      name,
      '${VrAvatarConstants.errExpectedRangePrefix}$min${VrAvatarConstants.enDash}$max${VrAvatarConstants.period}',
    );
  }
}

void _opaqueColor(int value, String name) {
  if (value < 0xff000000 || value > 0xffffffff) {
    throw ArgumentError.value(
      value,
      name,
      VrAvatarConstants.errExpectedOpaqueColor,
    );
  }
}

int _readInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! int) {
    throw FormatException(
      '${VrAvatarConstants.errAvatarPrefix}$key${VrAvatarConstants.errMustBeIntegerSuffix}',
    );
  }
  return value;
}

double _readDouble(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! num || !value.isFinite) {
    throw FormatException(
      '${VrAvatarConstants.errAvatarPrefix}$key${VrAvatarConstants.errMustBeFiniteSuffix}',
    );
  }
  return value.toDouble();
}
