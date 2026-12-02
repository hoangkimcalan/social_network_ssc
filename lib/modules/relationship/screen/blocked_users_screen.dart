import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_dialog_action_row.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../post/utilities/post_widgets.dart';
import '../cubit/relationship_cubit.dart';
import '../cubit/relationship_state.dart';
import '../model/relationship_models.dart';

class BlockedUsersScreen extends StatelessWidget {
  const BlockedUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tài khoản đã chặn')),
      body: BlocConsumer<RelationshipCubit, RelationshipState>(
        listenWhen: (previous, current) =>
            previous.message != current.message && current.message != null,
        listener: (context, state) {
          if (state.actionSucceeded) {
            AppSnackbar.showSuccess(context, state.message!);
          } else {
            AppSnackbar.showError(context, state.message!);
          }
          context.read<RelationshipCubit>().consumeMessage();
        },
        builder: (context, state) {
          if (state.status == RelationshipStatus.loading &&
              state.blocked.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == RelationshipStatus.failure &&
              state.blocked.isEmpty) {
            return _BlockedError(
              message: state.message ?? 'Không thể tải danh sách đã chặn.',
              onRetry: context.read<RelationshipCubit>().loadBlockedUsers,
            );
          }
          return RefreshIndicator(
            onRefresh: context.read<RelationshipCubit>().loadBlockedUsers,
            child: state.blocked.isEmpty
                ? const _EmptyBlockedList()
                : NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification.metrics.extentAfter < 240) {
                        context
                            .read<RelationshipCubit>()
                            .loadMore(RelationshipListKind.blocked);
                      }
                      return false;
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: state.blocked.length +
                          (state.loadingMore == RelationshipListKind.blocked
                              ? 1
                              : 0),
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        if (index == state.blocked.length) {
                          return const Padding(
                            padding: EdgeInsets.all(12),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final user = state.blocked[index];
                        return _BlockedUserCard(
                          user: user,
                          busy: state.busyUserId == user.userId,
                        );
                      },
                    ),
                  ),
          );
        },
      ),
    );
  }
}

class _BlockedUserCard extends StatelessWidget {
  const _BlockedUserCard({required this.user, required this.busy});

  final RelationshipUser user;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: UserAvatar(url: user.avatarUrl, radius: 25),
        title: Text(
          user.fullName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: const Text('Đang bị bạn chặn'),
        trailing: busy
            ? const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : OutlinedButton(
                onPressed: () => _confirmUnblock(context),
                child: const Text('Bỏ chặn'),
              ),
      ),
    );
  }

  Future<void> _confirmUnblock(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Bỏ chặn tài khoản?'),
        content: Text(
          '${user.fullName} có thể xem hồ sơ và tương tác lại với bạn. '
          'Quan hệ bạn bè và theo dõi sẽ không tự khôi phục.',
        ),
        actions: <Widget>[
          AppDialogActionRow(
            cancelLabel: 'Hủy',
            actionLabel: 'Bỏ chặn',
            onCancel: () => Navigator.pop(dialogContext, false),
            onAction: () => Navigator.pop(dialogContext, true),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<RelationshipCubit>().unblock(user.userId);
    }
  }
}

class _EmptyBlockedList extends StatelessWidget {
  const _EmptyBlockedList();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: const <Widget>[
        SizedBox(height: 150),
        Icon(Icons.block_outlined, size: 58, color: AppColors.textSecondary),
        SizedBox(height: 12),
        Center(child: Text('Bạn chưa chặn tài khoản nào.')),
      ],
    );
  }
}

class _BlockedError extends StatelessWidget {
  const _BlockedError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.cloud_off, size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}
