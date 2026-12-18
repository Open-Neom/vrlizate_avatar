import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/models/vr_avatar_appearance.dart';
import '../domain/models/vr_avatar_preferences.dart';
import '../domain/models/vr_avatar_profile.dart';
import '../utils/constants/vr_avatar_constants.dart';
import '../utils/enums/vr_avatar_expression.dart';
import '../utils/enums/vr_avatar_eyewear.dart';
import '../utils/enums/vr_avatar_face_shape.dart';
import '../utils/enums/vr_avatar_facial_hair.dart';
import '../utils/enums/vr_avatar_hair_style.dart';
import '../utils/enums/vr_avatar_pattern.dart';
import '../utils/enums/vr_avatar_species.dart';
import '../utils/enums/vr_avatar_voice_gender.dart';
import 'vr_avatar_labels.dart';
import 'vr_avatar_preview.dart';

/// An embeddable form. The host owns identity, guards, persistence and navigation.
///
/// [onChanged] is a local preview callback; [onSave] commits a validated profile.
/// The form neither uploads appearance nor starts audio by itself. For a spatial
/// room, drive the same immutable models with joystick actions and render
/// [VrAvatarPreview] in the room texture instead of expecting touch input here.
class VrAvatarEditor extends StatefulWidget {
  const VrAvatarEditor({
    super.key,
    required this.initialValue,
    required this.displayName,
    required this.onSave,
    this.onChanged,
    this.labels = const VrAvatarLabels(),
  });

  final VrAvatarProfile initialValue;
  final String displayName;
  final FutureOr<void> Function(VrAvatarProfile value) onSave;
  final ValueChanged<VrAvatarProfile>? onChanged;
  final VrAvatarLabels labels;

  @override
  State<VrAvatarEditor> createState() => _VrAvatarEditorState();
}

class _VrAvatarEditorState extends State<VrAvatarEditor> {
  late VrAvatarProfile _draft = widget.initialValue;
  bool _dirty = false;
  bool _saving = false;
  bool _saved = false;
  bool _failed = false;
  int _saveGeneration = 0;

  @override
  void didUpdateWidget(VrAvatarEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    final identityChanged =
        oldWidget.initialValue.profileId != widget.initialValue.profileId;
    if (identityChanged ||
        (!_dirty &&
            !_saving &&
            oldWidget.initialValue != widget.initialValue)) {
      _draft = widget.initialValue;
      _dirty = false;
      _saved = false;
      _failed = false;
      _saving = false;
      _saveGeneration++;
    }
  }

  void _change(VrAvatarProfile value) {
    setState(() {
      _draft = value;
      _dirty = true;
      _saved = false;
      _failed = false;
    });
    widget.onChanged?.call(value);
  }

  Future<void> _save() async {
    if (_saving) return;
    final value = _draft;
    final generation = ++_saveGeneration;
    setState(() {
      _saving = true;
      _saved = false;
      _failed = false;
    });
    try {
      await widget.onSave(value);
      if (!mounted || generation != _saveGeneration) return;
      setState(() {
        _dirty = _draft != value;
        _saved = !_dirty;
      });
    } catch (_) {
      if (!mounted || generation != _saveGeneration) return;
      setState(() => _failed = true);
    } finally {
      if (mounted && generation == _saveGeneration) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = widget.labels;
    final appearance = _draft.appearance;
    final preferences = _draft.preferences;
    final theme = Theme.of(context);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.all(20),
      children: [
        Text(labels.title, style: theme.textTheme.headlineSmall),
        if (widget.displayName.isNotEmpty)
          Text(widget.displayName, style: theme.textTheme.titleMedium),
        Center(
          child: VrAvatarPreview(
            appearance: appearance,
            semanticLabel:
                '${labels.title}${VrAvatarConstants.colonSeparator}${labels.speciesName(appearance.species)}',
          ),
        ),
        Text(labels.appearance, style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        DropdownButtonFormField<VrAvatarSpecies>(
          key: ValueKey(
            '${VrAvatarConstants.speciesFieldKeyPrefix}${appearance.species.name}',
          ),
          initialValue: appearance.species,
          decoration: InputDecoration(labelText: labels.species),
          items: [
            for (final species in VrAvatarSpecies.values)
              DropdownMenuItem(
                value: species,
                child: Text(labels.speciesName(species)),
              ),
          ],
          onChanged: _saving
              ? null
              : (species) {
                  if (species != null) {
                    _change(
                      _draft.copyWith(
                        appearance: appearance.copyWith(species: species),
                      ),
                    );
                  }
                },
        ),
        const SizedBox(height: 16),
        _palette(
          labels.bodyColor,
          appearance.bodyColorArgb,
          (color) => _change(
            _draft.copyWith(
              appearance: appearance.copyWith(bodyColorArgb: color),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _palette(
          labels.accentColor,
          appearance.accentColorArgb,
          (color) => _change(
            _draft.copyWith(
              appearance: appearance.copyWith(accentColorArgb: color),
            ),
          ),
        ),
        if (appearance.species == VrAvatarSpecies.human) ...[
          const SizedBox(height: 12),
          _palette(
            labels.skinTone,
            appearance.skinToneArgb,
            (color) => _change(
              _draft.copyWith(
                appearance: appearance.copyWith(skinToneArgb: color),
              ),
            ),
            colors: VrAvatarAppearance.skinTonePalette,
          ),
          const SizedBox(height: 12),
          _palette(
            labels.hairColor,
            appearance.hairColorArgb,
            (color) => _change(
              _draft.copyWith(
                appearance: appearance.copyWith(hairColorArgb: color),
              ),
            ),
            colors: VrAvatarAppearance.hairColorPalette,
          ),
          const SizedBox(height: 12),
          _palette(
            labels.eyeColor,
            appearance.eyeColorArgb,
            (color) => _change(
              _draft.copyWith(
                appearance: appearance.copyWith(eyeColorArgb: color),
              ),
            ),
            colors: VrAvatarAppearance.eyeColorPalette,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<VrAvatarHairStyle>(
            key: ValueKey(
              '${VrAvatarConstants.hairStyleFieldKeyPrefix}${appearance.hairStyle.name}',
            ),
            initialValue: appearance.hairStyle,
            decoration: InputDecoration(labelText: labels.hairStyle),
            items: [
              for (final style in VrAvatarHairStyle.values)
                DropdownMenuItem(
                  value: style,
                  child: Text(labels.hairStyleName(style)),
                ),
            ],
            onChanged: _saving
                ? null
                : (style) {
                    if (style != null) {
                      _change(
                        _draft.copyWith(
                          appearance: appearance.copyWith(hairStyle: style),
                        ),
                      );
                    }
                  },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<VrAvatarFacialHair>(
            key: ValueKey(
              '${VrAvatarConstants.facialHairFieldKeyPrefix}${appearance.facialHair.name}',
            ),
            initialValue: appearance.facialHair,
            decoration: InputDecoration(labelText: labels.facialHair),
            items: [
              for (final beard in VrAvatarFacialHair.values)
                DropdownMenuItem(
                  value: beard,
                  child: Text(labels.facialHairName(beard)),
                ),
            ],
            onChanged: _saving
                ? null
                : (beard) {
                    if (beard != null) {
                      _change(
                        _draft.copyWith(
                          appearance: appearance.copyWith(facialHair: beard),
                        ),
                      );
                    }
                  },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<VrAvatarFaceShape>(
            key: ValueKey(
              '${VrAvatarConstants.faceShapeFieldKeyPrefix}${appearance.faceShape.name}',
            ),
            initialValue: appearance.faceShape,
            decoration: InputDecoration(labelText: labels.faceShape),
            items: [
              for (final shape in VrAvatarFaceShape.values)
                DropdownMenuItem(
                  value: shape,
                  child: Text(labels.faceShapeName(shape)),
                ),
            ],
            onChanged: _saving
                ? null
                : (shape) {
                    if (shape != null) {
                      _change(
                        _draft.copyWith(
                          appearance: appearance.copyWith(faceShape: shape),
                        ),
                      );
                    }
                  },
          ),
        ],
        const SizedBox(height: 12),
        DropdownButtonFormField<VrAvatarEyewear>(
          key: ValueKey(
            '${VrAvatarConstants.eyewearFieldKeyPrefix}${appearance.eyewear.name}',
          ),
          initialValue: appearance.eyewear,
          decoration: InputDecoration(labelText: labels.eyewear),
          items: [
            for (final eyewear in VrAvatarEyewear.values)
              DropdownMenuItem(
                value: eyewear,
                child: Text(labels.eyewearName(eyewear)),
              ),
          ],
          onChanged: _saving
              ? null
              : (eyewear) {
                  if (eyewear != null) {
                    _change(
                      _draft.copyWith(
                        appearance: appearance.copyWith(eyewear: eyewear),
                      ),
                    );
                  }
                },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<VrAvatarExpression>(
          key: ValueKey(
            '${VrAvatarConstants.expressionFieldKeyPrefix}${appearance.expression.name}',
          ),
          initialValue: appearance.expression,
          decoration: InputDecoration(labelText: labels.expression),
          items: [
            for (final expr in VrAvatarExpression.values)
              DropdownMenuItem(
                value: expr,
                child: Text(labels.expressionName(expr)),
              ),
          ],
          onChanged: _saving
              ? null
              : (expr) {
                  if (expr != null) {
                    _change(
                      _draft.copyWith(
                        appearance: appearance.copyWith(expression: expr),
                      ),
                    );
                  }
                },
        ),
        const SizedBox(height: 12),
        Text(
          '${labels.virtualHeight}${VrAvatarConstants.colonSeparator}${appearance.heightMeters.toStringAsFixed(2)}${VrAvatarConstants.metersSuffix}',
        ),
        Slider(
          key: const ValueKey(VrAvatarConstants.heightSliderKey),
          value: appearance.heightMeters,
          min: VrAvatarAppearance.minHeightMeters,
          max: VrAvatarAppearance.maxHeightMeters,
          divisions: 24,
          label:
              '${appearance.heightMeters.toStringAsFixed(2)}${VrAvatarConstants.metersSuffix}',
          onChanged: _saving
              ? null
              : (value) => _change(
                  _draft.copyWith(
                    appearance: appearance.copyWith(heightMeters: value),
                  ),
                ),
        ),
        _proportion(
          key: VrAvatarConstants.headScaleSliderKey,
          title: labels.headSize,
          value: appearance.headScale,
          min: VrAvatarAppearance.minHeadScale,
          max: VrAvatarAppearance.maxHeadScale,
          onChanged: (value) => _change(
            _draft.copyWith(appearance: appearance.copyWith(headScale: value)),
          ),
        ),
        _proportion(
          key: VrAvatarConstants.featureScaleSliderKey,
          title: labels.featureSize,
          value: appearance.featureScale,
          min: VrAvatarAppearance.minFeatureScale,
          max: VrAvatarAppearance.maxFeatureScale,
          onChanged: (value) => _change(
            _draft.copyWith(
              appearance: appearance.copyWith(featureScale: value),
            ),
          ),
        ),
        DropdownButtonFormField<VrAvatarPattern>(
          key: ValueKey(
            '${VrAvatarConstants.patternFieldKeyPrefix}${appearance.pattern.name}',
          ),
          initialValue: appearance.pattern,
          decoration: InputDecoration(labelText: labels.pattern),
          items: [
            for (final pattern in VrAvatarPattern.values)
              DropdownMenuItem(
                value: pattern,
                child: Text(labels.patternName(pattern)),
              ),
          ],
          onChanged: _saving
              ? null
              : (pattern) {
                  if (pattern != null) {
                    _change(
                      _draft.copyWith(
                        appearance: appearance.copyWith(pattern: pattern),
                      ),
                    );
                  }
                },
        ),
        const SizedBox(height: 24),
        DropdownButtonFormField<VrAvatarVoiceGender>(
          key: ValueKey('avatar-voice-${appearance.voiceGender.name}'),
          initialValue: appearance.voiceGender,
          decoration: InputDecoration(labelText: labels.voiceGender),
          items: [
            for (final voice in VrAvatarVoiceGender.values)
              DropdownMenuItem(
                value: voice,
                child: Text(labels.voiceGenderName(voice)),
              ),
          ],
          onChanged: _saving
              ? null
              : (voice) {
                  if (voice != null) {
                    _change(
                      _draft.copyWith(
                        appearance: appearance.copyWith(voiceGender: voice),
                      ),
                    );
                  }
                },
        ),
        const SizedBox(height: 24),
        Text(labels.preferences, style: theme.textTheme.titleLarge),
        SwitchListTile(
          key: const ValueKey(VrAvatarConstants.ownBodySwitchKey),
          contentPadding: EdgeInsets.zero,
          title: Text(labels.showOwnBody),
          value: preferences.showOwnBody,
          onChanged: _saving
              ? null
              : (value) => _change(
                  _draft.copyWith(
                    preferences: preferences.copyWith(showOwnBody: value),
                  ),
                ),
        ),
        SwitchListTile(
          key: const ValueKey(VrAvatarConstants.nameplatesSwitchKey),
          contentPadding: EdgeInsets.zero,
          title: Text(labels.showNameplates),
          value: preferences.showNameplates,
          onChanged: _saving
              ? null
              : (value) => _change(
                  _draft.copyWith(
                    preferences: preferences.copyWith(showNameplates: value),
                  ),
                ),
        ),
        SwitchListTile(
          key: const ValueKey(VrAvatarConstants.proximityVoiceSwitchKey),
          contentPadding: EdgeInsets.zero,
          title: Text(labels.proximityVoice),
          subtitle: Text(labels.voiceHint),
          value: preferences.proximityVoiceEnabled,
          onChanged: _saving
              ? null
              : (value) => _change(
                  _draft.copyWith(
                    preferences: preferences.copyWith(
                      proximityVoiceEnabled: value,
                    ),
                  ),
                ),
        ),
        Text(
          '${labels.personalSpace}${VrAvatarConstants.colonSeparator}${preferences.personalSpaceMeters.toStringAsFixed(1)}${VrAvatarConstants.metersSuffix}',
        ),
        Slider(
          key: const ValueKey(VrAvatarConstants.personalSpaceSliderKey),
          value: preferences.personalSpaceMeters,
          min: VrAvatarPreferences.minPersonalSpaceMeters,
          max: VrAvatarPreferences.maxPersonalSpaceMeters,
          divisions: 16,
          label:
              '${preferences.personalSpaceMeters.toStringAsFixed(1)}${VrAvatarConstants.metersSuffix}',
          onChanged: _saving
              ? null
              : (value) => _change(
                  _draft.copyWith(
                    preferences: preferences.copyWith(
                      personalSpaceMeters: value,
                    ),
                  ),
                ),
        ),
        if (_failed || _saved)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                _failed ? labels.saveError : labels.saved,
                style: TextStyle(
                  color: _failed ? theme.colorScheme.error : null,
                ),
              ),
            ),
          ),
        FilledButton(
          key: const ValueKey(VrAvatarConstants.saveButtonKey),
          onPressed: _saving ? null : _save,
          child: Text(_saving ? labels.saving : labels.save),
        ),
      ],
    );
  }

  Widget _proportion({
    required String key,
    required String title,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '$title${VrAvatarConstants.colonSeparator}${(value * 100).round()}${VrAvatarConstants.percentSuffix}',
      ),
      Slider(
        key: ValueKey(key),
        value: value,
        min: min,
        max: max,
        divisions: 20,
        label: '${(value * 100).round()}${VrAvatarConstants.percentSuffix}',
        semanticFormatterCallback: (value) =>
            '$title${VrAvatarConstants.spaceSeparator}${(value * 100).round()}${VrAvatarConstants.percentSuffix}',
        onChanged: _saving ? null : onChanged,
      ),
    ],
  );

  Widget _palette(
    String title,
    int selected,
    ValueChanged<int> onSelected, {
    List<int> colors = VrAvatarAppearance.palette,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final color in {...colors, selected})
                Semantics(
                  label:
                      '$title${VrAvatarConstants.spaceSeparator}${VrAvatarConstants.hexPrefix}${color.toRadixString(16).substring(2)}',
                  selected: color == selected,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Color(color),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 48),
                      padding: EdgeInsets.zero,
                      shape: const CircleBorder(),
                      side: BorderSide(
                        width: color == selected ? 3 : 1,
                        color: color == selected
                            ? Theme.of(context).colorScheme.onSurface
                            : Colors.transparent,
                      ),
                    ),
                    onPressed: _saving ? null : () => onSelected(color),
                    child: color == selected
                        ? const Icon(
                            Icons.check,
                            shadows: [Shadow(blurRadius: 2)],
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
            ],
          ),
        ],
      );
}
