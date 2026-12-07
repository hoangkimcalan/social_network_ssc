import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../chat/utilities/chat_app_bar_action.dart';
import '../../profile/cubit/profile_cubit.dart';
import '../../profile/cubit/profile_state.dart';
import '../../profile/utilities/user_search_app_bar_action.dart';
import '../cubit/feed_cubit.dart';
import '../cubit/feed_state.dart';
import '../model/post_models.dart';
import '../utilities/post_widgets.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.extentAfter < 500) {
      context.read<FeedCubit>().loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _openComposer() async {
    final created = await context.push<bool>(AppRoutes.createPost);
    if (created == true && mounted) {
      await context.read<FeedCubit>().loadFeed(refresh: true);
    }
  }

  Future<void> _edit(int postId) async {
    final changed = await context.push<bool>(AppRoutes.editPost(postId));
    if (changed == true && mounted) {
      await context.read<FeedCubit>().loadFeed(refresh: true);
    }
  }

  Future<void> _openPost(int postId) async {
    await context.push(AppRoutes.postDetail(postId));
    if (mounted) {
      await context.read<FeedCubit>().loadFeed(refresh: true);
    }
  }

  Future<void> _confirmDelete(int postId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa bài viết?'),
        content: const Text('Bài viết sẽ bị xóa khỏi bảng tin.'),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Xóa')),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<FeedCubit>().deletePost(postId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthCubit>().state.session;
    return Scaffold(
      appBar: AppBar(
        title: const Text('SQB HUST',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: const <Widget>[
          UserSearchAppBarAction(),
          ChatAppBarAction(),
        ],
      ),
      body: BlocConsumer<FeedCubit, FeedState>(
        listenWhen: (previous, current) =>
            previous.message != current.message && current.message != null,
        listener: (context, state) {
          if (state.message!.startsWith('Đã')) {
            AppSnackbar.showSuccess(context, state.message!);
          } else {
            AppSnackbar.showError(context, state.message!);
          }
          context.read<FeedCubit>().consumeMessage();
        },
        builder: (context, state) {
          if (state.status == FeedStatus.loading && state.posts.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == FeedStatus.failure && state.posts.isEmpty) {
            return _FeedError(
                message: state.message ?? 'Không thể tải bảng tin.');
          }
          return RefreshIndicator(
            onRefresh: () => context.read<FeedCubit>().loadFeed(refresh: true),
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: <Widget>[
                SliverToBoxAdapter(
                    child: _ComposerPrompt(onTap: _openComposer)),
                if (state.posts.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                        child: Text('Chưa có bài viết nào trên bảng tin.')),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
                    sliver: SliverList.builder(
                      itemCount: state.posts.length,
                      itemBuilder: (context, index) {
                        final post = state.posts[index];
                        return PostCard(
                          post: post,
                          currentUserId: session?.userId ?? 0,
                          onOpen: () => _openPost(post.postId),
                          onLike: () =>
                              context.read<FeedCubit>().toggleLike(post.postId),
                          onComment: () => _openPost(post.postId),
                          onProfile: post.author.hasUserProfile
                              ? () => _openProfile(post, session?.userId ?? 0)
                              : null,
                          onImageTap: (imageIndex) =>
                              _openImages(post.media, imageIndex),
                          onEdit: () => _edit(post.postId),
                          onDelete: () => _confirmDelete(post.postId),
                          onReport: post.author.userId == (session?.userId ?? 0)
                              ? null
                              : () => context.push(
                                    AppRoutes.reportTarget(
                                      type: 'POST',
                                      id: post.postId,
                                    ),
                                  ),
                        );
                      },
                    ),
                  ),
                if (state.isLoadingMore)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openProfile(SocialPost post, int currentUserId) {
    if (!post.author.hasUserProfile) return;
    context.push(post.author.userId == currentUserId
        ? AppRoutes.profile
        : AppRoutes.publicProfile(post.author.userId));
  }

  void _openImages(List<PostMedia> media, int index) {
    context.push(AppRoutes.imageViewer, extra: <String, dynamic>{
      'urls': media.map((item) => item.url).toList(),
      'index': index,
    });
  }
}

class _ComposerPrompt extends StatelessWidget {
  const _ComposerPrompt({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            BlocBuilder<ProfileCubit, ProfileState>(
              builder: (context, state) =>
                  UserAvatar(url: state.profile?.avatarUrl),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                onPressed: onTap,
                style:
                    OutlinedButton.styleFrom(alignment: Alignment.centerLeft),
                child: const Text('Bạn đang nghĩ gì?'),
              ),
            ),
            IconButton(
              tooltip: 'Đăng ảnh',
              onPressed: onTap,
              icon: const Icon(Icons.photo_library_outlined,
                  color: AppColors.success),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedError extends StatelessWidget {
  const _FeedError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.cloud_off_outlined,
              size: 48, color: AppColors.error),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: context.read<FeedCubit>().loadFeed,
            icon: const Icon(Icons.refresh),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }
}
