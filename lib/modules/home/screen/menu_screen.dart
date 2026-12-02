import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../auth/cubit/auth_state.dart';
import '../../profile/cubit/profile_cubit.dart';
import '../../profile/cubit/profile_state.dart';
import '../../post/utilities/post_widgets.dart';
import '../cubit/home_cubit.dart';
import '../cubit/home_state.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  static const List<_MenuShortcut> _commonShortcuts = <_MenuShortcut>[
    _MenuShortcut(
      label: 'Ngân hàng đề',
      icon: Icons.account_balance_outlined,
    ),
    _MenuShortcut(
      label: 'Bài viết',
      icon: Icons.article_outlined,
      subtitle: 'Bảng tin',
      tab: HomeTab.home,
    ),
    _MenuShortcut(
      label: 'Bạn bè',
      icon: Icons.people_outline_rounded,
      subtitle: 'Danh sách và lời mời',
      tab: HomeTab.friends,
    ),
    _MenuShortcut(
      label: 'Tin nhắn',
      icon: Icons.chat_bubble_outline_rounded,
    ),
    _MenuShortcut(
      label: 'Thông báo',
      icon: Icons.notifications_outlined,
      subtitle: 'Thông báo của bạn',
      tab: HomeTab.notifications,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final authRole = context.watch<AuthCubit>().state.session?.role;
    final profileRole = context.watch<ProfileCubit>().state.profile?.role;
    final role = (authRole ?? profileRole ?? '').toUpperCase();
    final shortcuts = <_MenuShortcut>[
      if (role == 'STUDENT')
        const _MenuShortcut(
          label: 'Đề xuất câu hỏi',
          icon: Icons.quiz_outlined,
          subtitle: 'Đề xuất của tôi',
          route: AppRoutes.submissions,
        ),
      if (role == 'STUDENT')
        const _MenuShortcut(
          label: 'Luyện tập câu hỏi',
          icon: Icons.psychology_alt_outlined,
          subtitle: 'Làm bài và đánh giá câu hỏi',
          route: AppRoutes.practiceCatalog,
        ),
      if (role == 'LECTURER' || role == 'ADMIN')
        const _MenuShortcut(
          label: 'Duyệt câu hỏi',
          icon: Icons.fact_check_outlined,
          subtitle: 'Phiên đang chờ duyệt',
          route: AppRoutes.questionReviews,
        ),
      if (role == 'LECTURER' || role == 'ADMIN')
        const _MenuShortcut(
          label: 'Lớp học phần',
          icon: Icons.school_outlined,
          subtitle: 'Sinh viên và lớp phụ trách',
          route: AppRoutes.courseClasses,
        ),
      if (role == 'LECTURER' || role == 'ADMIN')
        const _MenuShortcut(
          label: 'Đề thi',
          icon: Icons.description_outlined,
          subtitle: 'Tạo, quản lý và xuất đề',
          route: AppRoutes.exams,
        ),
      const _MenuShortcut(
        label: 'Danh mục môn học',
        icon: Icons.menu_book_outlined,
        subtitle: 'Môn học và chủ đề',
        route: AppRoutes.subjectCatalog,
      ),
      const _MenuShortcut(
        label: 'Gamification',
        icon: Icons.sports_esports_outlined,
        subtitle: 'Minigame, điểm danh và xếp hạng',
        route: AppRoutes.gamification,
      ),
      _MenuShortcut(
        label: role == 'ADMIN' ? 'Quản lý huy hiệu' : 'Huy hiệu',
        icon: Icons.workspace_premium_outlined,
        subtitle: role == 'ADMIN'
            ? 'Tạo, cấp và thu hồi huy hiệu'
            : 'Danh hiệu và thành tích của tôi',
        route: AppRoutes.badges,
      ),
      ..._commonShortcuts,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Menu')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          BlocBuilder<ProfileCubit, ProfileState>(
            builder: (context, state) {
              final profile = state.profile;
              return Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  leading: UserAvatar(url: profile?.avatarUrl, radius: 25),
                  title: Text(
                    profile?.fullName.isNotEmpty == true
                        ? profile!.fullName
                        : 'Hồ sơ của tôi',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    await context.push(AppRoutes.profile);
                    if (context.mounted) {
                      await context.read<ProfileCubit>().loadCurrentUser();
                    }
                  },
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          const Text(
            'Lối tắt',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.55,
            ),
            itemCount: shortcuts.length,
            itemBuilder: (context, index) {
              return _ShortcutCard(shortcut: shortcuts[index]);
            },
          ),
          const SizedBox(height: 24),
          const Text(
            'Tài khoản',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(
                    Icons.block_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Tài khoản đã chặn'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.blockedUsers),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.password_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('Đổi mật khẩu'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.changePassword),
                ),
                const Divider(height: 1),
                BlocBuilder<AuthCubit, AuthState>(
                  buildWhen: (previous, current) =>
                      previous.action != current.action ||
                      previous.actionStatus != current.actionStatus,
                  builder: (context, state) {
                    final isLoggingOut = state.action == AuthAction.logout &&
                        state.actionStatus == AuthActionStatus.loading;
                    return ListTile(
                      leading: isLoggingOut
                          ? const SizedBox.square(
                              dimension: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.logout_rounded,
                              color: AppColors.primary,
                            ),
                      title: const Text('Đăng xuất'),
                      enabled: !isLoggingOut,
                      onTap: isLoggingOut
                          ? null
                          : context.read<AuthCubit>().logout,
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuShortcut {
  const _MenuShortcut({
    required this.label,
    required this.icon,
    this.subtitle = 'Sắp ra mắt',
    this.route,
    this.tab,
  });

  final String label;
  final IconData icon;
  final String subtitle;
  final String? route;
  final HomeTab? tab;
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({required this.shortcut});

  final _MenuShortcut shortcut;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: shortcut.route != null
            ? () => context.push(shortcut.route!)
            : shortcut.tab != null
                ? () => context.read<HomeCubit>().selectTab(shortcut.tab!)
                : null,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(shortcut.icon, color: AppColors.primary, size: 26),
              const SizedBox(height: 7),
              Text(
                shortcut.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                shortcut.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
