import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../post/utilities/post_widgets.dart';
import '../cubit/friendship_cubit.dart';
import '../cubit/friendship_state.dart';
import '../model/friendship_models.dart';

class FriendshipScreen extends StatelessWidget {
  const FriendshipScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Bạn bè'),
          bottom: const TabBar(
            tabs: <Tab>[
              Tab(text: 'Danh sách bạn bè'),
              Tab(text: 'Lời mời kết bạn'),
            ],
          ),
        ),
        body: BlocConsumer<FriendshipCubit, FriendshipState>(
          listenWhen: (previous, current) =>
              previous.message != current.message && current.message != null,
          listener: (context, state) {
            if (state.message!.startsWith('Đã')) {
              AppSnackbar.showSuccess(context, state.message!);
            } else {
              AppSnackbar.showError(context, state.message!);
            }
            context.read<FriendshipCubit>().consumeMessage();
          },
          builder: (context, state) {
            if (state.status == FriendshipStatus.loading &&
                state.friends.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.status == FriendshipStatus.failure &&
                state.friends.isEmpty) {
              return _FriendError(
                message: state.message ?? 'Không thể tải danh sách bạn bè.',
                onRetry: context.read<FriendshipCubit>().load,
              );
            }
            return TabBarView(
              children: <Widget>[
                _FriendsTab(state: state),
                _RequestsTab(state: state),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FriendsTab extends StatelessWidget {
  const _FriendsTab({required this.state});

  final FriendshipState state;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: context.read<FriendshipCubit>().load,
      child: state.friends.isEmpty
          ? const _EmptyList(
              icon: Icons.people_outline, text: 'Bạn chưa có người bạn nào.')
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: state.friends.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final friend = state.friends[index];
                return Card(
                  child: ListTile(
                    onTap: () =>
                        context.push(AppRoutes.publicProfile(friend.userId)),
                    leading: UserAvatar(url: friend.avatarUrl),
                    title: Text(friend.fullName,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${friend.mutualFriends} bạn chung'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (_) => _confirmUnfriend(context, friend),
                      itemBuilder: (_) => const <PopupMenuEntry<String>>[
                        PopupMenuItem(
                            value: 'unfriend', child: Text('Hủy kết bạn')),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _confirmUnfriend(BuildContext context, FriendUser friend) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hủy kết bạn?'),
        content: Text('Bạn và ${friend.fullName} sẽ không còn là bạn bè.'),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Xác nhận')),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<FriendshipCubit>().unfriend(friend.userId);
    }
  }
}

class _RequestsTab extends StatelessWidget {
  const _RequestsTab({required this.state});

  final FriendshipState state;

  @override
  Widget build(BuildContext context) {
    if (state.received.isEmpty && state.sent.isEmpty) {
      return RefreshIndicator(
        onRefresh: context.read<FriendshipCubit>().load,
        child: const _EmptyList(
            icon: Icons.person_add_alt_1_outlined,
            text: 'Không có lời mời kết bạn nào.'),
      );
    }
    return RefreshIndicator(
      onRefresh: context.read<FriendshipCubit>().load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: <Widget>[
          Text('Lời mời đã nhận (${state.received.length})',
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ...state.received.map((item) => _RequestCard(
              item: item, busy: state.busyUserId == item.user.userId)),
          const SizedBox(height: 18),
          Text('Lời mời đã gửi (${state.sent.length})',
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ...state.sent.map((item) => _RequestCard(
              item: item, busy: state.busyUserId == item.user.userId)),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.item, required this.busy});

  final FriendRequestItem item;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final user = item.user;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            UserAvatar(
                url: user.avatarUrl,
                onTap: () =>
                    context.push(AppRoutes.publicProfile(user.userId))),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(user.fullName,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('${user.mutualFriends} bạn chung',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12)),
                  const SizedBox(height: 10),
                  if (busy)
                    const Center(child: CircularProgressIndicator())
                  else if (item.isIncoming)
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: FilledButton(
                            onPressed: () => context
                                .read<FriendshipCubit>()
                                .accept(user.userId),
                            child: const Text('Chấp nhận'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => context
                                .read<FriendshipCubit>()
                                .decline(user.userId),
                            child: const Text('Từ chối'),
                          ),
                        ),
                      ],
                    )
                  else
                    OutlinedButton(
                      onPressed: () =>
                          context.read<FriendshipCubit>().cancel(user.userId),
                      child: const Text('Hủy lời mời'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyList extends StatelessWidget {
  const _EmptyList({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          const SizedBox(height: 140),
          Icon(icon, size: 56, color: AppColors.textSecondary),
          const SizedBox(height: 12),
          Center(child: Text(text)),
        ],
      );
}

class _FriendError extends StatelessWidget {
  const _FriendError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Thử lại')),
          ],
        ),
      );
}
