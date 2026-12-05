import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/modules/auth/cubit/auth_cubit.dart';
import 'package:socialnetwork/modules/auth/cubit/auth_state.dart';
import 'package:socialnetwork/modules/auth/model/auth_session.dart';
import 'package:socialnetwork/modules/auth/repository/auth_repository.dart';

void main() {
  test('logout and account switch clean realtime session resources', () async {
    final repository = _FakeAuthRepository(<AuthSession>[
      _session(userId: 1, username: 'account-one'),
      _session(userId: 2, username: 'account-two'),
    ]);
    var cleanupCount = 0;
    final cubit = AuthCubit(
      repository,
      onSessionEnded: () async => cleanupCount++,
    );

    await cubit.login(email: 'one@example.com', password: 'password');
    expect(cubit.state.session?.userId, 1);
    expect(cleanupCount, 1);

    await cubit.logout();
    expect(cubit.state.sessionStatus, AuthSessionStatus.unauthenticated);
    expect(cubit.state.session, isNull);
    expect(cleanupCount, 2);

    await cubit.login(email: 'two@example.com', password: 'password');
    expect(cubit.state.session?.userId, 2);
    expect(cleanupCount, 3);

    await cubit.close();
    await repository.dispose();
  });

  test('expired session also cleans realtime resources', () async {
    final repository = _FakeAuthRepository(<AuthSession>[
      _session(userId: 1, username: 'account-one'),
    ]);
    var cleanupCount = 0;
    final cubit = AuthCubit(
      repository,
      onSessionEnded: () async => cleanupCount++,
    );

    repository.expireSession();
    await pumpEventQueue();

    expect(cleanupCount, 1);
    expect(cubit.state.sessionStatus, AuthSessionStatus.unauthenticated);

    await cubit.close();
    await repository.dispose();
  });
}

AuthSession _session({required int userId, required String username}) {
  return AuthSession(
    userId: userId,
    username: username,
    role: 'STUDENT',
    accessToken: 'access-$userId',
    refreshToken: 'refresh-$userId',
    verified: true,
    profileCompleted: true,
    tokenType: 'ACCESS',
    accountState: 'ACTIVE',
  );
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this._sessions);

  final List<AuthSession> _sessions;
  final StreamController<void> _expiredController =
      StreamController<void>.broadcast();
  var _loginIndex = 0;

  @override
  Stream<void> get sessionExpired => _expiredController.stream;

  void expireSession() => _expiredController.add(null);

  Future<void> dispose() => _expiredController.close();

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    return _sessions[_loginIndex++];
  }

  @override
  Future<void> logout() async {}

  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {}

  @override
  Future<void> refreshSession() async {}

  @override
  Future<void> clearSession() async {}
}
