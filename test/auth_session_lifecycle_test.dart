import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/core/constants/api_response_codes.dart';
import 'package:socialnetwork/core/constants/error_response.dart';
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
    expect(cleanupCount, 0);

    await cubit.logout();
    expect(cubit.state.sessionStatus, AuthSessionStatus.unauthenticated);
    expect(cubit.state.session, isNull);
    expect(cleanupCount, 1);

    await cubit.login(email: 'two@example.com', password: 'password');
    expect(cubit.state.session?.userId, 2);
    expect(cleanupCount, 1);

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

    await cubit.login(email: 'one@example.com', password: 'password');
    repository.expireSession();
    await pumpEventQueue();

    expect(cleanupCount, 1);
    expect(cubit.state.sessionStatus, AuthSessionStatus.unauthenticated);

    await cubit.close();
    await repository.dispose();
  });

  test('late expired event after logout cannot invalidate the next login',
      () async {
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
    await cubit.logout();
    repository.expireSession();
    await pumpEventQueue();
    await cubit.login(email: 'two@example.com', password: 'password');
    await pumpEventQueue();

    expect(cleanupCount, 1);
    expect(cubit.state.sessionStatus, AuthSessionStatus.authenticated);
    expect(cubit.state.session?.userId, 2);

    await cubit.close();
    await repository.dispose();
  });

  test('connection failure while restoring does not delete the saved session',
      () async {
    final repository = _FakeAuthRepository(
      const <AuthSession>[],
      restoreError: const ApiException(
        code: ApiResponseCodes.connectionError,
        message: 'Không có kết nối Internet.',
      ),
    );
    var cleanupCount = 0;
    final cubit = AuthCubit(
      repository,
      onSessionEnded: () async => cleanupCount++,
    );

    await cubit.restoreSession();

    expect(repository.clearSessionCount, 0);
    expect(cleanupCount, 0);
    expect(cubit.state.sessionStatus, AuthSessionStatus.unauthenticated);
    expect(cubit.state.action, AuthAction.restore);
    expect(cubit.state.actionStatus, AuthActionStatus.failure);

    await cubit.close();
    await repository.dispose();
  });

  test('confirmed authentication failure clears the saved session', () async {
    final repository = _FakeAuthRepository(
      const <AuthSession>[],
      restoreError: const ApiException(
        code: ApiResponseCodes.tokenInvalidOrExpired,
        message: 'Phiên đăng nhập đã hết hạn.',
        httpStatus: 401,
      ),
    );
    var cleanupCount = 0;
    final cubit = AuthCubit(
      repository,
      onSessionEnded: () async => cleanupCount++,
    );

    await cubit.restoreSession();

    expect(repository.clearSessionCount, 1);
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
  _FakeAuthRepository(this._sessions, {this.restoreError});

  final List<AuthSession> _sessions;
  final ApiException? restoreError;
  final StreamController<void> _expiredController =
      StreamController<void>.broadcast();
  var _loginIndex = 0;
  var clearSessionCount = 0;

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
  Future<AuthSession?> restoreSession() async {
    final error = restoreError;
    if (error != null) throw error;
    return null;
  }

  @override
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {}

  @override
  Future<void> refreshSession() async {}

  @override
  Future<void> clearSession() async {
    clearSessionCount++;
  }
}
