import 'dart:async';

import 'package:flutter/material.dart';

import 'core/constants/app_constants.dart';
import 'core/constants/app_router.dart';
import 'core/constants/app_routes.dart';
import 'core/constants/app_theme.dart';
import 'modules/auth/cubit/auth_cubit.dart';
import 'modules/auth/cubit/auth_state.dart';
import 'modules/notification/repository/push_notification_service.dart';
import 'modules/notification/utilities/notification_navigation.dart';

class SocialNetworkApp extends StatefulWidget {
  const SocialNetworkApp({
    required this.authCubit,
    required this.pushNotificationService,
    super.key,
  });

  final AuthCubit authCubit;
  final PushNotificationService pushNotificationService;

  @override
  State<SocialNetworkApp> createState() => _SocialNetworkAppState();
}

class _SocialNetworkAppState extends State<SocialNetworkApp> {
  late final AppRouter _appRouter = AppRouter(
    widget.authCubit,
    widget.pushNotificationService,
  );
  late final StreamSubscription<Map<String, dynamic>>
      _pushNavigationSubscription;
  late final StreamSubscription<AuthState> _authSubscription;
  Map<String, dynamic>? _pendingPushData;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(widget.pushNotificationService.requestPermission());
    });
    _pendingPushData =
        widget.pushNotificationService.takeInitialNavigationData();
    _pushNavigationSubscription =
        widget.pushNotificationService.navigationRequests.listen((data) {
      _pendingPushData = data;
      _openPendingPush();
    });
    _authSubscription = widget.authCubit.stream.listen((state) {
      if (state.isAuthenticated) _openPendingPush();
    });
    _openPendingPush();
  }

  void _openPendingPush() {
    final data = _pendingPushData;
    final authState = widget.authCubit.state;
    if (data == null || !authState.isAuthenticated) return;
    _pendingPushData = null;
    final role = authState.session?.role.toUpperCase();
    final destination = NotificationNavigation.fromRemoteData(
          data,
          isLecturer: role == 'LECTURER' || role == 'ADMIN',
        ) ??
        AppRoutes.home;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _appRouter.router.push(destination);
    });
  }

  @override
  void dispose() {
    _pushNavigationSubscription.cancel();
    _authSubscription.cancel();
    _appRouter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _appRouter.router,
    );
  }
}
