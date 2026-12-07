import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/auth_session.dart';
import '../repository/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(
    this._repository, {
    Future<void> Function()? onSessionEnded,
    Future<void> Function(AuthSession session)? onSessionStarted,
  })  : _onSessionEnded = onSessionEnded ?? _emptySessionCleanup,
        _onSessionStarted = onSessionStarted ?? _emptySessionActivation,
        super(const AuthState()) {
    _sessionExpiredSubscription = _repository.sessionExpired.listen((_) {
      final session = state.session;
      if (_handlingSessionExpiration ||
          state.sessionStatus != AuthSessionStatus.authenticated ||
          session == null) {
        return;
      }
      unawaited(_handleSessionExpired(session.userId));
    });
  }

  final AuthRepository _repository;
  final Future<void> Function() _onSessionEnded;
  final Future<void> Function(AuthSession session) _onSessionStarted;
  late final StreamSubscription<void> _sessionExpiredSubscription;
  bool _handlingSessionExpiration = false;

  static Future<void> _emptySessionCleanup() async {}
  static Future<void> _emptySessionActivation(AuthSession session) async {}

  Future<void> _cleanupSessionResources() async {
    try {
      await _onSessionEnded();
    } on Object {
      // Local cleanup must never prevent logout or session expiration.
    }
  }

  Future<void> _activateSessionResources(AuthSession session) async {
    try {
      await _onSessionStarted(session);
    } on Object {
      // Push/realtime activation must never invalidate a valid login session.
    }
  }

  Future<void> _handleSessionExpired(int expiredUserId) async {
    if (_handlingSessionExpiration ||
        state.sessionStatus != AuthSessionStatus.authenticated ||
        state.session?.userId != expiredUserId) {
      return;
    }
    _handlingSessionExpiration = true;
    try {
      await _cleanupSessionResources();
      if (isClosed ||
          state.sessionStatus != AuthSessionStatus.authenticated ||
          state.session?.userId != expiredUserId) {
        return;
      }
      emit(
        const AuthState(
          sessionStatus: AuthSessionStatus.unauthenticated,
          actionStatus: AuthActionStatus.failure,
          message: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        ),
      );
    } finally {
      _handlingSessionExpiration = false;
    }
  }

  Future<void> restoreSession() async {
    if (isClosed) return;
    emit(
      state.copyWith(
        sessionStatus: AuthSessionStatus.checking,
        action: AuthAction.restore,
        actionStatus: AuthActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      final session = await _repository.restoreSession();
      if (session == null) await _cleanupSessionResources();
      if (isClosed) return;
      emit(
        state.copyWith(
          sessionStatus: session != null
              ? AuthSessionStatus.authenticated
              : AuthSessionStatus.unauthenticated,
          actionStatus: AuthActionStatus.idle,
          session: session,
          clearSession: session == null,
          clearMessage: true,
        ),
      );
      if (session != null) {
        unawaited(_activateSessionResources(session));
      }
    } on ApiException catch (error) {
      if (error.isAuthenticationFailure) {
        await _repository.clearSession();
        await _cleanupSessionResources();
      }
      if (isClosed) return;
      emit(
        AuthState(
          sessionStatus: AuthSessionStatus.unauthenticated,
          action: AuthAction.restore,
          actionStatus: AuthActionStatus.failure,
          message: error.isAuthenticationFailure
              ? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'
              : '${error.message} Phiên đã lưu vẫn được giữ lại.',
        ),
      );
    } on Object {
      // Không xóa token khi secure storage hoặc hệ điều hành tạm thời không đọc
      // được dữ liệu. Chỉ phản hồi xác thực 401/403 mới được phép hủy phiên.
      if (isClosed) return;
      emit(
        const AuthState(
          sessionStatus: AuthSessionStatus.unauthenticated,
          action: AuthAction.restore,
          actionStatus: AuthActionStatus.failure,
          message: 'Không thể đọc phiên đã lưu. Dữ liệu đăng nhập chưa bị xóa.',
        ),
      );
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final hasActiveSession =
        state.sessionStatus == AuthSessionStatus.authenticated &&
            state.session != null;
    emit(
      state.copyWith(
        action: AuthAction.login,
        actionStatus: AuthActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      if (hasActiveSession) {
        await _cleanupSessionResources();
      }
      final session = await _repository.login(
        email: email,
        password: password,
      );
      emit(
        state.copyWith(
          sessionStatus: AuthSessionStatus.authenticated,
          action: AuthAction.login,
          actionStatus: AuthActionStatus.success,
          session: session,
          message: 'Đăng nhập thành công.',
        ),
      );
      unawaited(_activateSessionResources(session));
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          sessionStatus: AuthSessionStatus.unauthenticated,
          action: AuthAction.login,
          actionStatus: AuthActionStatus.failure,
          message: error.message,
          clearSession: true,
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          sessionStatus: AuthSessionStatus.unauthenticated,
          action: AuthAction.login,
          actionStatus: AuthActionStatus.failure,
          message: 'Không thể đăng nhập. Vui lòng thử lại.',
          clearSession: true,
        ),
      );
    }
  }

  Future<void> logout() async {
    emit(
      state.copyWith(
        action: AuthAction.logout,
        actionStatus: AuthActionStatus.loading,
        clearMessage: true,
      ),
    );
    await _cleanupSessionResources();
    await _repository.logout();
    if (isClosed) return;
    emit(
      const AuthState(
        sessionStatus: AuthSessionStatus.unauthenticated,
        action: AuthAction.logout,
        actionStatus: AuthActionStatus.success,
        message: 'Đã đăng xuất.',
      ),
    );
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    emit(
      state.copyWith(
        action: AuthAction.changePassword,
        actionStatus: AuthActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      await _repository.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
      );
      await _cleanupSessionResources();
      await _repository.clearSession();
      if (isClosed) return;
      emit(
        const AuthState(
          sessionStatus: AuthSessionStatus.unauthenticated,
          action: AuthAction.changePassword,
          actionStatus: AuthActionStatus.success,
          message: 'Đổi mật khẩu thành công. Vui lòng đăng nhập lại.',
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          action: AuthAction.changePassword,
          actionStatus: AuthActionStatus.failure,
          message: error.message,
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          action: AuthAction.changePassword,
          actionStatus: AuthActionStatus.failure,
          message: 'Không thể đổi mật khẩu. Vui lòng thử lại.',
        ),
      );
    }
  }

  Future<void> refreshSession() async {
    emit(
      state.copyWith(
        action: AuthAction.refresh,
        actionStatus: AuthActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      await _repository.refreshSession();
      emit(
        state.copyWith(
          action: AuthAction.refresh,
          actionStatus: AuthActionStatus.success,
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          action: AuthAction.refresh,
          actionStatus: AuthActionStatus.failure,
          message: error.message,
        ),
      );
    }
  }

  void consumeMessage() {
    emit(
      state.copyWith(
        action: AuthAction.none,
        actionStatus: AuthActionStatus.idle,
        clearMessage: true,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _sessionExpiredSubscription.cancel();
    return super.close();
  }
}
