import 'package:flutter/material.dart';

import 'core/constants/app_constants.dart';
import 'core/constants/app_router.dart';
import 'core/constants/app_theme.dart';
import 'modules/auth/cubit/auth_cubit.dart';

class SocialNetworkApp extends StatefulWidget {
  const SocialNetworkApp({required this.authCubit, super.key});

  final AuthCubit authCubit;

  @override
  State<SocialNetworkApp> createState() => _SocialNetworkAppState();
}

class _SocialNetworkAppState extends State<SocialNetworkApp> {
  late final AppRouter _appRouter = AppRouter(widget.authCubit);

  @override
  void dispose() {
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
