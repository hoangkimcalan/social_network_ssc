import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/app_dialog_action_row.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../cubit/profile_posts_cubit.dart';
import '../cubit/profile_posts_state.dart';
import '../model/post_models.dart';
import 'post_widgets.dart';

class ProfilePostsSection extends StatelessWidget {
  const ProfilePostsSection({
    required this.currentUserId,
    required this.isOwnProfile,
    super.key,
  });

  final int currentUserId;
  final bool isOwnProfile;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfilePostsCubit, ProfilePostsState>(
      listenWhen: (previous, current) =>
          previous.message != current.message && current.message != null,
      listener: (context, state) {
        if (state.actionSucceeded) {
          AppSnackbar.showSuccess(context, state.message!);
        } else {
          AppSnackbar.showError(context, state.message!);
        }
        context.read<ProfilePostsCubit>().consumeMessage();
      },
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Text(
                'Bài viết',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (state.status == ProfilePostsStatus.loading &&
                state.posts.isEmpty)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.status == ProfilePostsStatus.failure &&
                state.posts.isEmpty)
              _ProfilePostsError(
                message: state.message ??
                    'Không thể tải bài viết trên trang cá nhân.',
              )
            else if (state.posts.isEmpty)
              const _EmptyProfilePosts()
            else
              ...state.posts.map(
                (post) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: PostCard(
                    post: post,
                    currentUserId: isOwnProfile ? currentUserId : -1,
                    onOpen: () => _openPost(context, post.postId),
                    onLike: () => context
                        .read<ProfilePostsCubit>()
                        .toggleLike(post.postId),
                    onComment: () => _openPost(context, post.postId),
                    onProfile: null,
                    onImageTap: (index) =>
                        _openImages(context, post.media, index),
                    onEdit: isOwnProfile
                        ? () => _editPost(context, post.postId)
                        : null,
                    onDelete: isOwnProfile
                        ? () => _confirmDelete(context, post.postId)
                        : null,
                    onReport: isOwnProfile
                        ? null
                        : () => context.push(
                              AppRoutes.reportTarget(
                                type: 'POST',
                                id: post.postId,
                              ),
                            ),
                  ),
                ),
              ),
            if (state.isLoadingMore)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.hasNext)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 2, 16, 18),
                child: Center(
                  child: Text(
                    'Kéo lên để tải thêm',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _openPost(BuildContext context, int postId) async {
    await context.push(AppRoutes.postDetail(postId));
    if (context.mounted) {
      await context.read<ProfilePostsCubit>().load(refresh: true);
    }
  }

  Future<void> _editPost(BuildContext context, int postId) async {
    final changed = await context.push<bool>(AppRoutes.editPost(postId));
    if (changed == true && context.mounted) {
      await context.read<ProfilePostsCubit>().load(refresh: true);
    }
  }

  void _openImages(
    BuildContext context,
    List<PostMedia> media,
    int index,
  ) {
    context.push(AppRoutes.imageViewer, extra: <String, dynamic>{
      'urls': media.map((item) => item.url).toList(growable: false),
      'index': index,
    });
  }

  Future<void> _confirmDelete(BuildContext context, int postId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa bài viết?'),
        content:
            const Text('Bài viết sẽ bị xóa khỏi trang cá nhân và bảng tin.'),
        actions: <Widget>[
          AppDialogActionRow(
            cancelLabel: 'Hủy',
            actionLabel: 'Xóa',
            onCancel: () => dialogContext.pop(false),
            onAction: () => dialogContext.pop(true),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<ProfilePostsCubit>().deletePost(postId);
    }
  }
}

class _EmptyProfilePosts extends StatelessWidget {
  const _EmptyProfilePosts();

  @override
  Widget build(BuildContext context) {
    return const Card(
      margin: EdgeInsets.fromLTRB(12, 0, 12, 24),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 30),
        child: Column(
          children: <Widget>[
            Icon(
              Icons.article_outlined,
              size: 44,
              color: AppColors.textSecondary,
            ),
            SizedBox(height: 10),
            Text('Chưa có bài viết nào.'),
          ],
        ),
      ),
    );
  }
}

class _ProfilePostsError extends StatelessWidget {
  const _ProfilePostsError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: <Widget>[
            const Icon(Icons.cloud_off_outlined, color: AppColors.error),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: context.read<ProfilePostsCubit>().load,
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}
