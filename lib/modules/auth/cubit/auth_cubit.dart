import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../repository/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthState()) {
    _sessionExpiredSubscription = _repository.sessionExpired.listen((_) {
      emit(
        const AuthState(
          sessionStatus: AuthSessionStatus.unauthenticated,
          actionStatus: AuthActionStatus.failure,
          message: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        ),
      );
    });
  }

  final AuthRepository _repository;
  late final StreamSubscription<void> _sessionExpiredSubscription;

  Future<void> restoreSession() async {
    emit(state.copyWith(sessionStatus: AuthSessionStatus.checking));
    try {
      final session = await _repository.restoreSession();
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
    } on Object {
      await _repository.clearSession();
      emit(
        const AuthState(sessionStatus: AuthSessionStatus.unauthenticated),
      );
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    emit(
      state.copyWith(
        action: AuthAction.login,
        actionStatus: AuthActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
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
    await _repository.logout();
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
      await _repository.clearSession();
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
