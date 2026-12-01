import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../modules/auth/cubit/auth_cubit.dart';
import '../../modules/auth/cubit/auth_state.dart';
import '../../modules/auth/screen/change_password_screen.dart';
import '../../modules/auth/screen/login_screen.dart';
import '../../modules/auth/screen/splash_screen.dart';
import '../../modules/home/cubit/home_cubit.dart';
import '../../modules/home/screen/home_shell_screen.dart';
import '../../modules/profile/cubit/profile_cubit.dart';
import '../../modules/profile/repository/user_repository.dart';
import '../../modules/profile/screen/edit_profile_screen.dart';
import '../../modules/profile/screen/public_profile_screen.dart';
import '../../modules/question_submission/cubit/submission_cubit.dart';
import '../../modules/question_submission/repository/submission_repository.dart';
import '../../modules/question_submission/screen/propose_submission_screen.dart';
import '../../modules/question_submission/screen/submission_detail_screen.dart';
import '../../modules/question_submission/screen/submissions_screen.dart';
import '../utilities/go_router_refresh_stream.dart';
import 'app_routes.dart';

class AppRouter {
  AppRouter(this._authCubit) {
    _refreshStream = GoRouterRefreshStream(_authCubit.stream);
    router = GoRouter(
      initialLocation: AppRoutes.splash,
      refreshListenable: _refreshStream,
      redirect: _redirect,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.splash,
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (context, state) {
            return MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<HomeCubit>(create: (context) => HomeCubit()),
                BlocProvider<ProfileCubit>(
                  create: (context) =>
                      ProfileCubit(context.read<UserRepository>())
                        ..loadCurrentUser(),
                ),
              ],
              child: const HomeShellScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.profile,
          redirect: (context, state) => AppRoutes.home,
        ),
        GoRoute(
          path: AppRoutes.editProfile,
          builder: (context, state) {
            return BlocProvider<ProfileCubit>(
              create: (context) => ProfileCubit(context.read<UserRepository>())
                ..loadCurrentUser(),
              child: const EditProfileScreen(),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutes.profile}/:userId',
          builder: (context, state) {
            final userId = int.tryParse(state.pathParameters['userId'] ?? '');
            if (userId == null || userId <= 0) {
              return const _InvalidUserIdScreen();
            }
            return BlocProvider<ProfileCubit>(
              create: (context) => ProfileCubit(context.read<UserRepository>())
                ..loadUserById(userId),
              child: PublicProfileScreen(userId: userId),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.changePassword,
          builder: (context, state) => const ChangePasswordScreen(),
        ),
        GoRoute(
          path: AppRoutes.submissions,
          builder: (context, state) {
            return BlocProvider<SubmissionCubit>(
              create: (context) =>
                  SubmissionCubit(context.read<SubmissionRepository>())
                    ..loadSubmissions(),
              child: const SubmissionsScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.proposeSubmission,
          builder: (context, state) {
            return BlocProvider<SubmissionCubit>(
              create: (context) =>
                  SubmissionCubit(context.read<SubmissionRepository>()),
              child: const ProposeSubmissionScreen(),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutes.submissions}/:sessionId',
          builder: (context, state) {
            final sessionId =
                int.tryParse(state.pathParameters['sessionId'] ?? '');
            if (sessionId == null || sessionId <= 0) {
              return const _InvalidSessionIdScreen();
            }
            return BlocProvider<SubmissionCubit>(
              create: (context) =>
                  SubmissionCubit(context.read<SubmissionRepository>())
                    ..loadDetail(sessionId),
              child: SubmissionDetailScreen(sessionId: sessionId),
            );
          },
        ),
      ],
    );
  }

  final AuthCubit _authCubit;
  late final GoRouterRefreshStream _refreshStream;
  late final GoRouter router;

  String? _redirect(BuildContext context, GoRouterState routerState) {
    final authState = _authCubit.state;
    final location = routerState.matchedLocation;
    final isSplash = location == AppRoutes.splash;
    final isLogin = location == AppRoutes.login;
    final isChangingPassword = location == AppRoutes.changePassword;

    if (authState.sessionStatus == AuthSessionStatus.initial ||
        authState.sessionStatus == AuthSessionStatus.checking) {
      return isSplash ? null : AppRoutes.splash;
    }

    if (!authState.isAuthenticated) {
      return isLogin ? null : AppRoutes.login;
    }

    if (authState.requiresPasswordChange) {
      return isChangingPassword ? null : AppRoutes.changePassword;
    }

    if (isSplash || isLogin) {
      return AppRoutes.home;
    }
    return null;
  }

  void dispose() {
    router.dispose();
    _refreshStream.dispose();
  }
}

class _InvalidUserIdScreen extends StatelessWidget {
  const _InvalidUserIdScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('ID người dùng không hợp lệ.')),
    );
  }
}

class _InvalidSessionIdScreen extends StatelessWidget {
  const _InvalidSessionIdScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('ID phiên đề xuất không hợp lệ.')),
    );
  }
}
