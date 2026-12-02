import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/post_models.dart';
import '../repository/post_repository.dart';
import 'profile_posts_state.dart';

class ProfilePostsCubit extends Cubit<ProfilePostsState> {
  ProfilePostsCubit(
    this._repository, {
    this.profileUserId,
  }) : super(const ProfilePostsState());

  final PostRepository _repository;

  /// Null means the authenticated user's own profile and uses GET /posts/me.
  final int? profileUserId;

  bool get isOwnProfile => profileUserId == null;

  Future<void> load({bool refresh = false}) async {
    if (state.status == ProfilePostsStatus.loading && !refresh) return;
    emit(state.copyWith(
      status: ProfilePostsStatus.loading,
      clearMessage: true,
      actionSucceeded: false,
      clearAfter: refresh,
    ));
    try {
      final page = await _loadPage();
      emit(ProfilePostsState(
        status: page.items.isEmpty
            ? ProfilePostsStatus.empty
            : ProfilePostsStatus.success,
        posts: page.items,
        hasNext: page.hasNext,
        after: page.after,
      ));
    } on ApiException catch (error) {
      _emitLoadFailure(error.message);
    } on Object {
      _emitLoadFailure('Không thể tải bài viết trên trang cá nhân.');
    }
  }

  Future<void> loadMore() async {
    if (!state.hasNext || state.isLoadingMore || state.after == null) return;
    emit(state.copyWith(isLoadingMore: true, clearMessage: true));
    try {
      final page = await _loadPage(after: state.after);
      final ids = state.posts.map((post) => post.postId).toSet();
      emit(state.copyWith(
        status: ProfilePostsStatus.success,
        posts: <SocialPost>[
          ...state.posts,
          ...page.items.where((post) => ids.add(post.postId)),
        ],
        hasNext: page.hasNext,
        after: page.after,
        isLoadingMore: false,
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        isLoadingMore: false,
        message: error.message,
        actionSucceeded: false,
      ));
    } on Object {
      emit(state.copyWith(
        isLoadingMore: false,
        message: 'Không thể tải thêm bài viết.',
        actionSucceeded: false,
      ));
    }
  }

  Future<void> toggleLike(int postId) async {
    final index = state.posts.indexWhere((post) => post.postId == postId);
    if (index < 0) return;
    final current = state.posts[index];
    final optimistic = current.copyWith(
      reactedByMe: !current.reactedByMe,
      reactCount: current.reactedByMe
          ? (current.reactCount - 1).clamp(0, 1 << 31)
          : current.reactCount + 1,
    );
    _replace(index, optimistic);
    try {
      final result = await _repository.toggleLike(postId: postId);
      _replace(
        index,
        optimistic.copyWith(
          reactedByMe: result.reacted,
          reactCount: result.count,
        ),
      );
    } on Object {
      _replace(index, current);
      emit(state.copyWith(
        message: 'Không thể cập nhật lượt thích.',
        actionSucceeded: false,
      ));
    }
  }

  Future<void> deletePost(int postId) async {
    if (!isOwnProfile || state.busyPostId != null) return;
    emit(state.copyWith(
      busyPostId: postId,
      clearMessage: true,
      actionSucceeded: false,
    ));
    try {
      await _repository.deletePost(postId);
      final posts = state.posts
          .where((post) => post.postId != postId)
          .toList(growable: false);
      emit(state.copyWith(
        status: posts.isEmpty
            ? ProfilePostsStatus.empty
            : ProfilePostsStatus.success,
        posts: posts,
        clearBusyPost: true,
        message: 'Đã xóa bài viết.',
        actionSucceeded: true,
      ));
    } on ApiException catch (error) {
      _emitActionFailure(error.message);
    } on Object {
      _emitActionFailure('Không thể xóa bài viết.');
    }
  }

  void consumeMessage() => emit(state.copyWith(
        clearMessage: true,
        actionSucceeded: false,
      ));

  Future<CursorPage<SocialPost>> _loadPage({String? after}) {
    final userId = profileUserId;
    return userId == null
        ? _repository.getMyPosts(after: after)
        : _repository.getUserPosts(userId: userId, after: after);
  }

  void _replace(int index, SocialPost post) {
    final posts = List<SocialPost>.of(state.posts)..[index] = post;
    emit(state.copyWith(posts: posts, clearMessage: true));
  }

  void _emitLoadFailure(String message) {
    emit(state.copyWith(
      status: ProfilePostsStatus.failure,
      message: message,
      actionSucceeded: false,
    ));
  }

  void _emitActionFailure(String message) {
    emit(state.copyWith(
      clearBusyPost: true,
      message: message,
      actionSucceeded: false,
    ));
  }
}
