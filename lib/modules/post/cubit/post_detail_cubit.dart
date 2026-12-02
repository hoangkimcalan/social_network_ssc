import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/post_models.dart';
import '../repository/post_repository.dart';
import 'post_detail_state.dart';

class PostDetailCubit extends Cubit<PostDetailState> {
  PostDetailCubit(this._repository) : super(const PostDetailState());

  final PostRepository _repository;

  Future<void> load(int postId) async {
    emit(const PostDetailState(status: PostDetailStatus.loading));
    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        _repository.getPost(postId),
        _repository.getComments(postId: postId),
      ]);
      final post = results[0] as SocialPost;
      final comments = results[1] as CursorPage<PostComment>;
      emit(PostDetailState(
        status: PostDetailStatus.success,
        post: post,
        comments: comments.items,
        hasNext: comments.hasNext,
        after: comments.after,
      ));
    } on ApiException catch (error) {
      emit(PostDetailState(
        status: PostDetailStatus.failure,
        message: error.message,
      ));
    } on Object {
      emit(const PostDetailState(
        status: PostDetailStatus.failure,
        message: 'Không thể tải chi tiết bài viết.',
      ));
    }
  }

  Future<void> addComment(String content) async {
    final post = state.post;
    if (post == null || state.isActionLoading) return;
    emit(state.copyWith(
      action: PostDetailAction.comment,
      clearMessage: true,
    ));
    try {
      await _repository.createComment(
        postId: post.postId,
        content: content,
        parentCommentId: state.replyingTo?.commentId,
      );
      final page = await _repository.getComments(postId: post.postId);
      emit(state.copyWith(
        action: PostDetailAction.none,
        post: post.copyWith(commentCount: post.commentCount + 1),
        comments: page.items,
        hasNext: page.hasNext,
        after: page.after,
        clearReply: true,
        message: 'Đã đăng bình luận.',
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
          action: PostDetailAction.none, message: error.message));
    } on Object {
      emit(state.copyWith(
        action: PostDetailAction.none,
        message: 'Không thể đăng bình luận.',
      ));
    }
  }

  Future<void> loadMoreComments() async {
    final post = state.post;
    if (post == null ||
        !state.hasNext ||
        state.isLoadingMore ||
        state.after == null) {
      return;
    }
    emit(state.copyWith(isLoadingMore: true, clearMessage: true));
    try {
      final page = await _repository.getComments(
        postId: post.postId,
        after: state.after,
      );
      final ids = state.comments.map((item) => item.commentId).toSet();
      emit(state.copyWith(
        comments: <PostComment>[
          ...state.comments,
          ...page.items.where((item) => ids.add(item.commentId)),
        ],
        hasNext: page.hasNext,
        after: page.after,
        isLoadingMore: false,
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(isLoadingMore: false, message: error.message));
    } on Object {
      emit(state.copyWith(
        isLoadingMore: false,
        message: 'Không thể tải thêm bình luận.',
      ));
    }
  }

  Future<void> deleteComment(int commentId) async {
    final post = state.post;
    if (post == null || state.isActionLoading) return;
    emit(state.copyWith(action: PostDetailAction.deleteComment));
    try {
      await _repository.deleteComment(commentId);
      final page = await _repository.getComments(postId: post.postId);
      emit(state.copyWith(
        action: PostDetailAction.none,
        post: post.copyWith(
          commentCount: (post.commentCount - 1).clamp(0, 1 << 31),
        ),
        comments: page.items,
        hasNext: page.hasNext,
        after: page.after,
        message: 'Đã xóa bình luận.',
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
          action: PostDetailAction.none, message: error.message));
    } on Object {
      emit(state.copyWith(
        action: PostDetailAction.none,
        message: 'Không thể xóa bình luận.',
      ));
    }
  }

  Future<void> toggleLike() async {
    final post = state.post;
    if (post == null) return;
    final optimistic = post.copyWith(
      reactedByMe: !post.reactedByMe,
      reactCount: post.reactedByMe
          ? (post.reactCount - 1).clamp(0, 1 << 31)
          : post.reactCount + 1,
    );
    emit(state.copyWith(post: optimistic, clearMessage: true));
    try {
      final result = await _repository.toggleLike(postId: post.postId);
      emit(state.copyWith(
          post: optimistic.copyWith(
        reactedByMe: result.reacted,
        reactCount: result.count,
      )));
    } on Object {
      emit(state.copyWith(
          post: post, message: 'Không thể cập nhật lượt thích.'));
    }
  }

  Future<void> deletePost() async {
    final post = state.post;
    if (post == null || state.isActionLoading) return;
    emit(state.copyWith(action: PostDetailAction.deletePost));
    try {
      await _repository.deletePost(post.postId);
      emit(state.copyWith(
        action: PostDetailAction.none,
        postsDeleted: true,
        message: 'Đã xóa bài viết.',
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
          action: PostDetailAction.none, message: error.message));
    } on Object {
      emit(state.copyWith(
        action: PostDetailAction.none,
        message: 'Không thể xóa bài viết.',
      ));
    }
  }

  void replyTo(PostComment comment) =>
      emit(state.copyWith(replyingTo: comment));
  void cancelReply() => emit(state.copyWith(clearReply: true));
  void consumeMessage() => emit(state.copyWith(clearMessage: true));
}
