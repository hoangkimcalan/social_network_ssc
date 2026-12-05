import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';

class UserSearchAppBarAction extends StatelessWidget {
  const UserSearchAppBarAction({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Tìm kiếm người dùng',
      onPressed: () => context.push(AppRoutes.userSearch),
      icon: const Icon(Icons.search_rounded),
    );
  }
}
