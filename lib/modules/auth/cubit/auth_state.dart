import 'package:equatable/equatable.dart';

import '../model/auth_session.dart';

enum AuthSessionStatus { initial, checking, authenticated, unauthenticated }

enum AuthAction { none, restore, login, logout, changePassword, refresh }

enum AuthActionStatus { idle, loading, success, failure }

class AuthState extends Equatable {
  const AuthState({
    this.sessionStatus = AuthSessionStatus.initial,
    this.action = AuthAction.none,
    this.actionStatus = AuthActionStatus.idle,
    this.session,
    this.message,
  });

  final AuthSessionStatus sessionStatus;
  final AuthAction action;
  final AuthActionStatus actionStatus;
  final AuthSession? session;
  final String? message;

  bool get isAuthenticated => sessionStatus == AuthSessionStatus.authenticated;
  bool get isActionLoading => actionStatus == AuthActionStatus.loading;
  bool get requiresPasswordChange => session?.requiresPasswordChange == true;

  AuthState copyWith({
    AuthSessionStatus? sessionStatus,
    AuthAction? action,
    AuthActionStatus? actionStatus,
    AuthSession? session,
    String? message,
    bool clearSession = false,
    bool clearMessage = false,
  }) {
    return AuthState(
      sessionStatus: sessionStatus ?? this.sessionStatus,
      action: action ?? this.action,
      actionStatus: actionStatus ?? this.actionStatus,
      session: clearSession ? null : session ?? this.session,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        sessionStatus,
        action,
        actionStatus,
        session,
        message,
      ];
}
