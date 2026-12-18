# vrlizate_avatar

![Arquitectura de vrlizate_avatar](doc/overview.png)

Sistema de identidad espacial y personalización de avatares 3D para el **VRlizate SDK** (`v1.0.0`): 6 especies procedurales, editor visual ligero en Flutter, vista previa 2D/3D, emotes sociales, lip-sync por voz, cosméticos de expedición, códigos compartibles `VRLZ-AV1:` y preferencias personales de comodidad VR.

> Versión actual: **1.0.0**. Consulta [CHANGELOG.md](CHANGELOG.md). Desacoplado de autenticación, bases de datos y renderizadores: tu app anfitriona conserva la autoridad sobre la cuenta y el almacenamiento.

---

## ¿Qué resuelve y cuándo usarlo?

- **Personalización inmediata sin artistas 3D:** ofrece 6 especies (`human`, `robot`, `orb`, `fox`, `axolotl`, `sprout`) con colores cuerpo/acento ARGB, altura (`1.0–2.2 m`), escala de cabeza/rasgos y patrones (`solid`, `spots`, `stripes`).
- **Editor listo para incrustar (`VrAvatarEditor`):** permite editar y guardar cambios sobre tu propio servicio de perfil; conserva el borrador ante errores de red y descarta escrituras obsoletas si cambia de sesión.
- **Emotes y voz reactiva (`VrAvatarEmoteState`):** anima cabeza, manos y apertura de boca en `neutral`, `wave`, `nod`, `cheer`, `point` y `speaking`.
- **Portabilidad con códigos `VRLZ-AV1:` (`VrAvatarShareCodeCodec`):** comparte avatares entre dispositivos en un string base64url validado (separando apariencia pública de preferencias privadas).

---

## Instalación

```yaml
dependencies:
  vrlizate_avatar: ^1.0.0
```

---

## Ejemplos de implementación

Consulta los 3 escenarios verificables en [example/vrlizate_avatar_example.dart](example/vrlizate_avatar_example.dart).

### 1. Incrustar el editor visual conectado a tu perfil host (`VrAvatarEditor`)

```dart
import 'package:vrlizate_avatar/vrlizate_avatar.dart';

VrAvatarEditor(
  initialValue: avatarForCurrentProfile,
  displayName: currentUser.name,
  onSave: (avatar) => myAvatarStore.save(avatar.profileId, avatar.toJson()),
);
```

### 2. Crear una apariencia desde catálogo y exportar código `VRLZ-AV1:`

```dart
final appearance = VrAvatarPresetCatalog.defaultForSpecies(
  VrAvatarSpecies.axolotl,
).copyWith(
  bodyColorArgb: 0xff8258c9,
  accentColorArgb: 0xff7ef0dd,
  pattern: VrAvatarPattern.spots,
);

final profile = VrAvatarProfile(profileId: 'user_42', appearance: appearance);
final code = VrAvatarShareCodeCodec.encode(profile, includePreferences: false);
final imported = VrAvatarShareCodeCodec.decode(code, overrideProfileId: 'friend_99');
```

### 3. Evaluar emotes sociales y apertura de boca por amplitud de voz

```dart
final speaking = VrAvatarEmoteState.evaluate(
  emote: VrAvatarEmote.speaking,
  elapsedSeconds: elapsed,
  voiceAmplitude: micLevel,
);
// speaking.mouthOpenness (0.0..1.0) y speaking.pose listos para vrlizate_scene
```

---

## API principal y reglas de seguridad

| Clase | Función principal |
| --- | --- |
| `VrAvatarProfile` & `VrAvatarAppearance` | Modelo inmutable validado (`toJson` privado vs. `toPublicJson` sin preferencias). |
| `VrAvatarPresetCatalog` | 6 presets curados (`explorer`, `cyber-bot`, `lumen-orb`, `ember-fox`, `coral-axolotl`, `moss-sprout`). |
| `VrAvatarShareCodeCodec` | Codificador/decodificador compacto `VRLZ-AV1:`. |
| `VrAvatarEmote` & `VrAvatarEmoteState` | Animación procedural de gestos sociales y lip-sync de voz. |
| `VrAvatarCosmeticCatalog` | 4 accesorios de expedición (`expedition_canopy`, `expedition_aurora`, `expedition_neon`, `expedition_wayfinder`). |
| `VrAvatarEditor` & `VrAvatarPreview` | Widgets Flutter ligeros con etiquetas en español (`VrAvatarTranslationConstants`). |
| `VrTriCameraBodyFusionEngine` & `VrUltrasonicTofSolver` | Cinemática de cuerpo/hombros y fusión multi-cámara para avatares en 3D. |

> **Regla de autoridad:** `profileId` es una referencia, nunca una prueba de autenticación, y un `cosmeticId` dentro de un JSON o código compartido nunca otorga propiedad por sí mismo: la app anfitriona debe validar el dueño autenticado y el pasaporte de recompensas antes de equipar o guardar.

---

## Verificación

```sh
flutter analyze
flutter test
```

## Licencia

Apache License 2.0 — consulta [LICENSE](LICENSE).
