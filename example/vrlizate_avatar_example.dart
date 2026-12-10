import 'package:vrlizate_avatar/vrlizate_avatar.dart';

/// Minimal example creating a validated host-owned VR avatar profile.
VrAvatarProfile buildGuestProfile() {
  return VrAvatarProfile(profileId: 'guest_observatory_01');
}

void main() {
  final profile = buildGuestProfile();
  assert(profile.profileId == 'guest_observatory_01');
}
