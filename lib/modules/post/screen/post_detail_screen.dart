import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/content_validator.dart';
import '../../../core/utilities/date_time_formatter.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../cubit/post_detail_cubit.dart';
import '../cubit/post_detail_state.dart';
import '../model/post_models.dart';
import '../utilities/post_widgets.dart';

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({required this.postId, super.key});

  final int postId;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _commentFocus = FocusNode();

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocus.dispose();
    super.dispose();
  }

  void _submitComment() {
    final error = ContentValidator.text(
      value: _commentController.text,
      maxWords: 500,
      label: 'Bình luận',
    );
    if (error != null) {
      AppSnackbar.showError(context, error);
      return;
    }
    context.read<PostDetailCubit>().addComment(_commentController.text);
    _commentController.clear();
  }

  Future<void> _edit(int postId) async {
    final changed = await context.push<bool>(AppRoutes.editPost(postId));
    if (changed == true && mounted) {
      context.read<PostDetailCubit>().load(postId);
    }
  }

  Future<void> _deletePost() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa bài viết?'),
        content: const Text('Thao tác này không thể hoàn tác.'),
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
      context.read<PostDetailCubit>().deletePost();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.watch<AuthCubit>().state.session?.userId ?? 0;
    return BlocConsumer<PostDetailCubit, PostDetailState>(
      listenWhen: (previous, current) =>
          previous.message != current.message ||
          previous.postsDeleted != current.postsDeleted,
      listener: (context, state) {
        if (state.postsDeleted) {
          AppSnackbar.showSuccess(context, state.message ?? 'Đã xóa bài viết.');
          context.pop(true);
          return;
        }
        if (state.message != null) {
          final isSuccess = state.message!.startsWith('Đã');
          if (isSuccess) {
            AppSnackbar.showSuccess(context, state.message!);
          } else {
            AppSnackbar.showError(context, state.message!);
          }
          context.read<PostDetailCubit>().consumeMessage();
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('Bài viết')),
          body: switch (state.status) {
            PostDetailStatus.initial ||
            PostDetailStatus.loading =>
              const Center(child: CircularProgressIndicator()),
            PostDetailStatus.failure => _DetailError(
                message: state.message ?? 'Không thể tải bài viết.',
                onRetry: () =>
                    context.read<PostDetailCubit>().load(widget.postId),
              ),
            PostDetailStatus.success => RefreshIndicator(
                onRefresh: () =>
                    context.read<PostDetailCubit>().load(widget.postId),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 110),
                  children: <Widget>[
                    PostCard(
                      post: state.post!,
                      currentUserId: currentUserId,
                      onOpen: () {},
                      onLike: context.read<PostDetailCubit>().toggleLike,
                      onComment: () => _commentFocus.requestFocus(),
                      onProfile: state.post!.author.hasUserProfile
                          ? () => context.push(
                                state.post!.author.userId == currentUserId
                                    ? AppRoutes.profile
                                    : AppRoutes.publicProfile(
                                        state.post!.author.userId),
                              )
                          : null,
                      onImageTap: (index) => context
                          .push(AppRoutes.imageViewer, extra: <String, dynamic>{
                        'urls':
                            state.post!.media.map((item) => item.url).toList(),
                        'index': index,
                      }),
                      onEdit: () => _edit(state.post!.postId),
                      onDelete: _deletePost,
                      onReport: state.post!.author.userId == currentUserId
                          ? null
                          : () => context.push(
                                AppRoutes.reportTarget(
                                  type: 'POST',
                                  id: state.post!.postId,
                                ),
                              ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 8),
                      child: Text(
                        'Bình luận (${state.post!.commentCount})',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (state.comments.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                            child: Text(
                                'Chưa có bình luận. Hãy bắt đầu cuộc trò chuyện.')),
                      )
                    else
                      ...state.comments.map((comment) => _CommentTile(
                            comment: comment,
                            currentUserId: currentUserId,
                            onReply: () {
                              context.read<PostDetailCubit>().replyTo(comment);
                              _commentFocus.requestFocus();
                            },
                            onDelete: comment.author.userId == currentUserId
                                ? () => _confirmDeleteComment(comment.commentId)
                                : null,
                            onReport: comment.author.userId == currentUserId
                                ? null
                                : () => context.push(
                                      AppRoutes.reportTarget(
                                        type: 'COMMENT',
                                        id: comment.commentId,
                                      ),
                                    ),
                          )),
                    if (state.hasNext)
                      Center(
                        child: TextButton.icon(
                          onPressed: state.isLoadingMore
                              ? null
                              : context
                                  .read<PostDetailCubit>()
                                  .loadMoreComments,
                          icon: state.isLoadingMore
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.expand_more_rounded),
                          label: const Text('Xem thêm bình luận'),
                        ),
                      ),
                  ],
                ),
              ),
          },
          bottomSheet: state.status == PostDetailStatus.success
              ? _CommentComposer(
                  controller: _commentController,
                  focusNode: _commentFocus,
                  replyingTo: state.replyingTo,
                  submitting: state.action == PostDetailAction.comment,
                  onCancelReply: context.read<PostDetailCubit>().cancelReply,
                  onSubmit: _submitComment,
                )
              : null,
        );
      },
    );
  }

  Future<void> _confirmDeleteComment(int commentId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa bình luận?'),
        content: const Text('Bạn chỉ có thể xóa bình luận do chính mình đăng.'),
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
      context.read<PostDetailCubit>().deleteComment(commentId);
    }
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.comment,
    required this.currentUserId,
    required this.onReply,
    this.onDelete,
    this.onReport,
    this.indent = 0,
  });

  final PostComment comment;
  final int currentUserId;
  final VoidCallback onReply;
  final VoidCallback? onDelete;
  final VoidCallback? onReport;
  final double indent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: indent, bottom: 10),
      child: Column(
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              UserAvatar(
                url: comment.author.avatarUrl,
                radius: 18,
                onTap: () => context.push(
                  comment.author.userId == currentUserId
                      ? AppRoutes.profile
                      : AppRoutes.publicProfile(comment.author.userId),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 9),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(comment.author.fullName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(height: 3),
                            Text(comment.deleted
                                ? 'Bình luận đã bị xóa.'
                                : comment.content),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 8, top: 3),
                      child: Row(
                        children: <Widget>[
                          Text(DateTimeFormatter.short(comment.createdAt),
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary)),
                          if (!comment.deleted) ...<Widget>[
                            TextButton(
                                onPressed: onReply,
                                child: const Text('Trả lời')),
                            if (onDelete != null)
                              TextButton(
                                  onPressed: onDelete,
                                  child: const Text('Xóa')),
                            if (onReport != null)
                              TextButton(
                                  onPressed: onReport,
                                  child: const Text('Báo cáo')),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          ...comment.replies.map((reply) => _CommentTile(
                comment: reply,
                currentUserId: currentUserId,
                indent: 34,
                onReply: onReply,
                onDelete: reply.author.userId == currentUserId
                    ? () => context
                        .read<PostDetailCubit>()
                        .deleteComment(reply.commentId)
                    : null,
                onReport: reply.author.userId == currentUserId
                    ? null
                    : () => context.push(
                          AppRoutes.reportTarget(
                            type: 'COMMENT',
                            id: reply.commentId,
                          ),
                        ),
              )),
        ],
      ),
    );
  }
}

class _CommentComposer extends StatelessWidget {
  const _CommentComposer({
    required this.controller,
    required this.focusNode,
    required this.replyingTo,
    required this.submitting,
    required this.onCancelReply,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final PostComment? replyingTo;
  final bool submitting;
  final VoidCallback onCancelReply;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (replyingTo != null)
                Row(
                  children: <Widget>[
                    Expanded(
                        child: Text(
                            'Đang trả lời ${replyingTo!.author.fullName}',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textSecondary))),
                    IconButton(
                        onPressed: onCancelReply,
                        icon: const Icon(Icons.close, size: 18)),
                  ],
                ),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.newline,
                      decoration: const InputDecoration(
                          hintText: 'Viết bình luận...', isDense: true),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Gửi bình luận',
                    onPressed: submitting ? null : onSubmit,
                    icon: submitting
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send_rounded,
                            color: AppColors.primary),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailError extends StatelessWidget {
  const _DetailError({required this.message, required this.onRetry});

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
