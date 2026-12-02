import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../post/utilities/post_widgets.dart';
import '../cubit/relationship_cubit.dart';
import '../cubit/relationship_state.dart';
import '../model/relationship_models.dart';

class FollowRelationshipsScreen extends StatelessWidget {
  const FollowRelationshipsScreen({this.initialTab = 0, super.key});

  final int initialTab;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialTab.clamp(0, 1),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Theo dõi'),
          bottom: const TabBar(
            tabs: <Tab>[
              Tab(text: 'Người theo dõi'),
              Tab(text: 'Đang theo dõi'),
            ],
          ),
        ),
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
                state.followers.isEmpty &&
                state.following.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.status == RelationshipStatus.failure &&
                state.followers.isEmpty &&
                state.following.isEmpty) {
              return _RelationshipError(
                message: state.message ?? 'Không thể tải danh sách theo dõi.',
                onRetry: context.read<RelationshipCubit>().loadFollows,
              );
            }
            return TabBarView(
              children: <Widget>[
                _FollowList(
                  users: state.followers,
                  kind: RelationshipListKind.followers,
                  emptyText: 'Chưa có người nào theo dõi bạn.',
                  isLoadingMore:
                      state.loadingMore == RelationshipListKind.followers,
                  busyUserId: state.busyUserId,
                ),
                _FollowList(
                  users: state.following,
                  kind: RelationshipListKind.following,
                  emptyText: 'Bạn chưa theo dõi người nào.',
                  isLoadingMore:
                      state.loadingMore == RelationshipListKind.following,
                  busyUserId: state.busyUserId,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FollowList extends StatelessWidget {
  const _FollowList({
    required this.users,
    required this.kind,
    required this.emptyText,
    required this.isLoadingMore,
    required this.busyUserId,
  });

  final List<RelationshipUser> users;
  final RelationshipListKind kind;
  final String emptyText;
  final bool isLoadingMore;
  final int? busyUserId;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: context.read<RelationshipCubit>().loadFollows,
      child: users.isEmpty
          ? _EmptyRelationshipList(
              icon: Icons.people_outline_rounded,
              text: emptyText,
            )
          : NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.metrics.extentAfter < 240) {
                  context.read<RelationshipCubit>().loadMore(kind);
                }
                return false;
              },
              child: ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: users.length + (isLoadingMore ? 1 : 0),
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  if (index == users.length) {
                    return const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final user = users[index];
                  return _FollowUserCard(
                    user: user,
                    busy: busyUserId == user.userId,
                  );
                },
              ),
            ),
    );
  }
}

class _FollowUserCard extends StatelessWidget {
  const _FollowUserCard({required this.user, required this.busy});

  final RelationshipUser user;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final secondary = <String>[
      if (user.isFriend) 'Bạn bè',
      if (user.isFollowingMe && !user.isFriend) 'Theo dõi bạn',
      if (user.schoolFaculty?.isNotEmpty == true) user.schoolFaculty!,
    ].join(' · ');
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        onTap: () => context.push(AppRoutes.publicProfile(user.userId)),
        leading: UserAvatar(url: user.avatarUrl, radius: 25),
        title: Text(
          user.fullName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: secondary.isEmpty
            ? null
            : Text(
                secondary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
        trailing: busy
            ? const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : user.isFollowing
                ? OutlinedButton(
                    onPressed: () =>
                        context.read<RelationshipCubit>().unfollow(user.userId),
                    child: const Text('Bỏ theo dõi'),
                  )
                : FilledButton(
                    onPressed: () =>
                        context.read<RelationshipCubit>().follow(user.userId),
                    child: const Text('Theo dõi'),
                  ),
      ),
    );
  }
}

class _EmptyRelationshipList extends StatelessWidget {
  const _EmptyRelationshipList({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: <Widget>[
        const SizedBox(height: 150),
        Icon(icon, size: 58, color: AppColors.textSecondary),
        const SizedBox(height: 12),
        Center(child: Text(text)),
      ],
    );
  }
}

class _RelationshipError extends StatelessWidget {
  const _RelationshipError({required this.message, required this.onRetry});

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
