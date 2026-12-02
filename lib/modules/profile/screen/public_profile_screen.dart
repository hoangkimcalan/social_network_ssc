import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_dialog_action_row.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/app_toast.dart';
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
            context.read<ProfileCubit>().consumeAction();
          } else if (state.actionStatus == ProfileActionStatus.failure) {
            AppSnackbar.showError(context, message);
            context.read<ProfileCubit>().consumeAction();
          }
        },
        builder: (context, state) {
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
                onRefresh: () =>
                    context.read<ProfileCubit>().loadUserById(userId),
                child: ProfileView(
                  profile: state.profile!,
                  actions: <Widget>[
                    _FriendshipButton(
                      userId: userId,
                      relationship: state.profile!.relationship,
                      requestDirection: state.friendRequestDirection,
                      isLoading:
                          state.actionStatus == ProfileActionStatus.loading,
                    ),
                  ],
                ),
              ),
          };
        },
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
        onPressed: () => _confirmAndRun(
          context,
          title: 'Hủy kết bạn?',
          content: 'Bạn và người này sẽ không còn là bạn bè.',
          actionLabel: 'Hủy kết bạn',
          action: () => context.read<ProfileCubit>().unfriend(userId),
        ),
        icon: const Icon(Icons.people_rounded),
        label: const Text('Bạn bè'),
      );
    }

    final status = value?.friendRequestStatus.toUpperCase() ?? 'NONE';
    if (status == 'PENDING') {
      if (requestDirection == FriendRequestDirection.received) {
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            FilledButton.icon(
              onPressed: () =>
                  context.read<ProfileCubit>().acceptFriendRequest(userId),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Chấp nhận'),
            ),
            OutlinedButton(
              onPressed: () =>
                  context.read<ProfileCubit>().declineFriendRequest(userId),
              child: const Text('Xóa lời mời'),
            ),
          ],
        );
      }
      if (requestDirection != FriendRequestDirection.sent) {
        return OutlinedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.schedule_outlined),
          label: const Text('Lời mời đang chờ'),
        );
      }
      return OutlinedButton.icon(
        onPressed: () => _confirmAndRun(
          context,
          title: 'Rút lời mời kết bạn?',
          content: 'Lời mời đang chờ sẽ được hủy.',
          actionLabel: 'Rút lời mời',
          action: () =>
              context.read<ProfileCubit>().cancelFriendRequest(userId),
        ),
        icon: const Icon(Icons.schedule_send_outlined),
        label: const Text('Đã gửi lời mời'),
      );
    }

    return FilledButton.icon(
      onPressed: () => context.read<ProfileCubit>().sendFriendRequest(userId),
      icon: const Icon(Icons.person_add_alt_1_rounded),
      label: const Text('Thêm bạn bè'),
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
