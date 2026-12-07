import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/app_dialog_action_row.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/app_toast.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../post/cubit/profile_posts_cubit.dart';
import '../../post/utilities/profile_posts_section.dart';
import '../cubit/profile_cubit.dart';
import '../cubit/profile_state.dart';
import '../model/user_profile.dart';
import '../utilities/profile_view.dart';

class PublicProfileScreen extends StatelessWidget {
  const PublicProfileScreen({required this.userId, super.key});

  final int userId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hồ sơ người dùng')),
      body: BlocConsumer<ProfileCubit, ProfileState>(
        listenWhen: (previous, current) =>
            previous.actionStatus != current.actionStatus ||
            previous.message != current.message,
        listener: (context, state) {
          final message = state.message;
          if (message == null) {
            return;
          }
          if (state.actionStatus == ProfileActionStatus.success) {
            AppToast.showSuccess(context, message);
            final shouldClose = state.action == ProfileAction.block;
            context.read<ProfileCubit>().consumeAction();
            if (shouldClose) {
              _leaveBlockedProfile(context);
            }
          } else if (state.actionStatus == ProfileActionStatus.failure) {
            AppSnackbar.showError(context, message);
            context.read<ProfileCubit>().consumeAction();
          }
        },
        builder: (context, state) {
          if (state.isBlocked) {
            return _BlockedProfileNotice(
              onBack: () => _leaveBlockedProfile(context),
            );
          }
          return switch (state.status) {
            ProfileStatus.initial ||
            ProfileStatus.loading =>
              const Center(child: CircularProgressIndicator()),
            ProfileStatus.failure => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.person_off_outlined,
                        size: 48,
                        color: AppColors.error,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        state.message ?? 'Không thể tải hồ sơ người dùng.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () =>
                            context.read<ProfileCubit>().loadUserById(userId),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),
              ),
            ProfileStatus.empty => const Center(
                child: Text('Không có thông tin hồ sơ.'),
              ),
            ProfileStatus.success => RefreshIndicator(
                onRefresh: () => Future.wait<void>(<Future<void>>[
                  context.read<ProfileCubit>().loadUserById(userId),
                  context.read<ProfilePostsCubit>().load(refresh: true),
                ]),
                child: ProfileView(
                  profile: state.profile!,
                  onFriendsTap: () => AppSnackbar.showInfo(
                    context,
                    'Hiện chưa thể xem danh sách bạn bè của người dùng này.',
                  ),
                  onFollowsTap: () => AppSnackbar.showInfo(
                    context,
                    'Hiện chưa thể xem danh sách theo dõi của người dùng này.',
                  ),
                  onLoadMore: context.read<ProfilePostsCubit>().loadMore,
                  postsSection: ProfilePostsSection(
                    currentUserId:
                        context.watch<AuthCubit>().state.session?.userId ?? 0,
                    isOwnProfile: false,
                  ),
                  actionSection: _PublicProfileActionBar(
                    userId: userId,
                    profile: state.profile!,
                    requestDirection: state.friendRequestDirection,
                    isLoading:
                        state.actionStatus == ProfileActionStatus.loading,
                  ),
                ),
              ),
          };
        },
      ),
    );
  }

  void _leaveBlockedProfile(BuildContext context) {
    if (context.canPop()) {
      context.pop(true);
      return;
    }
    context.go(AppRoutes.home);
  }
}

class _BlockedProfileNotice extends StatelessWidget {
  const _BlockedProfileNotice({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const CircleAvatar(
              radius: 34,
              backgroundColor: AppColors.primaryLight,
              child: Icon(
                Icons.block_rounded,
                size: 34,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Đã chặn người dùng',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Bạn không thể xem hồ sơ hoặc tương tác với người này.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Quay lại'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PublicProfileActionBar extends StatelessWidget {
  const _PublicProfileActionBar({
    required this.userId,
    required this.profile,
    required this.requestDirection,
    required this.isLoading,
  });

  final int userId;
  final UserProfile profile;
  final FriendRequestDirection requestDirection;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: _FriendshipButton(
            userId: userId,
            relationship: profile.relationship,
            requestDirection: requestDirection,
            isLoading: isLoading,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FollowButton(
            userId: userId,
            isFollowing: profile.relationship?.isFollowed == true,
            isLoading: isLoading,
          ),
        ),
        const SizedBox(width: 8),
        _ProfileMoreMenu(
          userId: userId,
          fullName: profile.fullName,
          avatarUrl: profile.avatarUrl,
          isLoading: isLoading,
        ),
      ],
    );
  }
}

enum _ProfileMenuAction { message, report, block }

const ButtonStyle _profileActionButtonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll<Size>(Size(0, 48)),
  padding: WidgetStatePropertyAll<EdgeInsets>(
    EdgeInsets.symmetric(horizontal: 8),
  ),
  textStyle: WidgetStatePropertyAll<TextStyle>(
    TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
  ),
  shape: WidgetStatePropertyAll<OutlinedBorder>(
    RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(14)),
    ),
  ),
);

class _ProfileMoreMenu extends StatelessWidget {
  const _ProfileMoreMenu({
    required this.userId,
    required this.fullName,
    required this.isLoading,
    this.avatarUrl,
  });

  final int userId;
  final String fullName;
  final String? avatarUrl;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 48,
      child: PopupMenuButton<_ProfileMenuAction>(
        enabled: !isLoading,
        tooltip: 'Tùy chọn hồ sơ',
        position: PopupMenuPosition.under,
        onSelected: (action) => _handleAction(context, action),
        itemBuilder: (context) => <PopupMenuEntry<_ProfileMenuAction>>[
          const PopupMenuItem<_ProfileMenuAction>(
            value: _ProfileMenuAction.message,
            child: Row(
              children: <Widget>[
                Icon(Icons.chat_bubble_outline_rounded),
                SizedBox(width: 12),
                Text('Nhắn tin'),
              ],
            ),
          ),
          const PopupMenuDivider(),
          const PopupMenuItem<_ProfileMenuAction>(
            value: _ProfileMenuAction.report,
            child: Row(
              children: <Widget>[
                Icon(Icons.flag_outlined),
                SizedBox(width: 12),
                Text('Báo cáo người dùng'),
              ],
            ),
          ),
          const PopupMenuItem<_ProfileMenuAction>(
            value: _ProfileMenuAction.block,
            child: Row(
              children: <Widget>[
                Icon(Icons.block_rounded, color: AppColors.error),
                SizedBox(width: 12),
                Text('Chặn', style: TextStyle(color: AppColors.error)),
              ],
            ),
          ),
        ],
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.divider),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Center(
            child: Icon(Icons.more_horiz_rounded, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    _ProfileMenuAction action,
  ) async {
    switch (action) {
      case _ProfileMenuAction.message:
        await context.push(
          AppRoutes.directChat(userId),
          extra: <String, dynamic>{
            'title': fullName,
            'avatar_url': avatarUrl,
          },
        );
      case _ProfileMenuAction.report:
        await context.push(
          AppRoutes.reportTarget(type: 'USER', id: userId),
        );
      case _ProfileMenuAction.block:
        await _confirmBlock(context);
    }
  }

  Future<void> _confirmBlock(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Chặn người dùng?'),
        content: const Text(
          'Hai người sẽ không thể xem hồ sơ, nhắn tin hoặc tương tác với '
          'nhau. Quan hệ bạn bè và theo dõi hai chiều cũng sẽ bị hủy.',
        ),
        actions: <Widget>[
          AppDialogActionRow(
            cancelLabel: 'Hủy',
            actionLabel: 'Chặn',
            onCancel: () => Navigator.pop(dialogContext, false),
            onAction: () => Navigator.pop(dialogContext, true),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<ProfileCubit>().block(userId);
    }
  }
}

class _FollowButton extends StatelessWidget {
  const _FollowButton({
    required this.userId,
    required this.isFollowing,
    required this.isLoading,
  });

  final int userId;
  final bool isFollowing;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isFollowing) {
      return OutlinedButton.icon(
        style: _profileActionButtonStyle,
        onPressed: isLoading
            ? null
            : () => context.read<ProfileCubit>().unfollow(userId),
        icon: const Icon(Icons.person_remove_outlined, size: 18),
        label: const Text(
          'Bỏ theo dõi',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }
    return OutlinedButton.icon(
      style: _profileActionButtonStyle,
      onPressed:
          isLoading ? null : () => context.read<ProfileCubit>().follow(userId),
      icon: const Icon(Icons.person_add_outlined, size: 18),
      label: const Text(
        'Theo dõi',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _FriendshipButton extends StatelessWidget {
  const _FriendshipButton({
    required this.userId,
    required this.relationship,
    required this.requestDirection,
    required this.isLoading,
  });

  final int userId;
  final UserRelationship? relationship;
  final FriendRequestDirection requestDirection;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const FilledButton(
        style: _profileActionButtonStyle,
        onPressed: null,
        child: SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    final value = relationship;
    final isFriend = value?.isFriend == true ||
        value?.friendRequestStatus.toUpperCase() == 'ACCEPTED';
    if (isFriend) {
      return FilledButton.tonalIcon(
        style: _profileActionButtonStyle,
        onPressed: () => _confirmAndRun(
          context,
          title: 'Hủy kết bạn?',
          content: 'Bạn và người này sẽ không còn là bạn bè.',
          actionLabel: 'Hủy kết bạn',
          action: () => context.read<ProfileCubit>().unfriend(userId),
        ),
        icon: const Icon(Icons.people_rounded, size: 18),
        label: const Text('Bạn bè', maxLines: 1),
      );
    }

    final status = value?.friendRequestStatus.toUpperCase() ?? 'NONE';
    if (status == 'PENDING') {
      if (requestDirection == FriendRequestDirection.received) {
        return FilledButton.icon(
          style: _profileActionButtonStyle,
          onPressed: () => _showFriendRequestActions(context),
          icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
          label: const Text(
            'Phản hồi',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        );
      }
      if (requestDirection != FriendRequestDirection.sent) {
        return OutlinedButton.icon(
          style: _profileActionButtonStyle,
          onPressed: null,
          icon: const Icon(Icons.schedule_outlined, size: 18),
          label: const Text(
            'Đang chờ',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        );
      }
      return OutlinedButton.icon(
        style: _profileActionButtonStyle,
        onPressed: () => _confirmAndRun(
          context,
          title: 'Rút lời mời kết bạn?',
          content: 'Lời mời đang chờ sẽ được hủy.',
          actionLabel: 'Rút lời mời',
          action: () =>
              context.read<ProfileCubit>().cancelFriendRequest(userId),
        ),
        icon: const Icon(Icons.schedule_send_outlined, size: 18),
        label: const Text(
          'Đã gửi lời mời',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    return FilledButton.icon(
      style: _profileActionButtonStyle,
      onPressed: () => context.read<ProfileCubit>().sendFriendRequest(userId),
      icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
      label: const Text(
        'Thêm bạn bè',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Future<void> _showFriendRequestActions(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Phản hồi lời mời kết bạn',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  sheetContext.pop();
                  context.read<ProfileCubit>().acceptFriendRequest(userId);
                },
                icon: const Icon(Icons.check_rounded),
                label: const Text('Chấp nhận'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  sheetContext.pop();
                  context.read<ProfileCubit>().declineFriendRequest(userId);
                },
                icon: const Icon(Icons.close_rounded),
                label: const Text('Xóa lời mời'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmAndRun(
    BuildContext context, {
    required String title,
    required String content,
    required String actionLabel,
    required Future<void> Function() action,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(content),
          actions: <Widget>[
            AppDialogActionRow(
              cancelLabel: 'Đóng',
              actionLabel: actionLabel,
              onCancel: () => Navigator.of(dialogContext).pop(false),
              onAction: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
        );
      },
    );
    if (confirmed == true && context.mounted) {
      await action();
    }
  }
}
