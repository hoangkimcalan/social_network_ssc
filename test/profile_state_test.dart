import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/modules/profile/cubit/profile_state.dart';
import 'package:socialnetwork/modules/profile/model/user_profile.dart';

void main() {
  test('blocking clears cached profile and keeps a safe blocked state', () {
    final profile = UserProfile.fromJson(<String, dynamic>{
      'id': 87,
      'full_name': 'Người dùng thử nghiệm',
      'role': 'STUDENT',
    });
    final loaded = ProfileState(
      status: ProfileStatus.success,
      profile: profile,
    );

    final blocked = loaded.copyWith(
      action: ProfileAction.block,
      actionStatus: ProfileActionStatus.success,
      isBlocked: true,
      clearProfile: true,
    );

    expect(blocked.isBlocked, isTrue);
    expect(blocked.profile, isNull);
    expect(blocked.action, ProfileAction.block);
  });
}
