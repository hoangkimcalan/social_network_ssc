import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/post_models.dart';
import '../repository/post_repository.dart';
import 'feed_state.dart';

class FeedCubit extends Cubit<FeedState> {
  FeedCubit(this._repository, {required int userId})
      : _userId = userId,
        super(const FeedState());

  final PostRepository _repository;
  final int _userId;

  Future<void> loadFeed({bool refresh = false}) async {
    if (state.status == FeedStatus.loading && !refresh) return;
    if (!refresh && state.status == FeedStatus.initial) {
      final cached = _repository.getCachedFeed(_userId);
      if (cached.isNotEmpty) {
        emit(FeedState(status: FeedStatus.success, posts: cached));
      } else {
        emit(state.copyWith(status: FeedStatus.loading, clearMessage: true));
      }
    } else {
      emit(state.copyWith(status: FeedStatus.loading, clearMessage: true));
    }
    try {
      final page = await _repository.getFeed(userId: _userId);
      emit(FeedState(
        status: FeedStatus.success,
        posts: page.items,
        hasNext: page.hasNext,
        after: page.after,
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(status: FeedStatus.failure, message: error.message));
    } on Object {
      emit(state.copyWith(
        status: FeedStatus.failure,
        message: 'Không thể tải bảng tin. Vui lòng thử lại.',
      ));
    }
  }

  Future<void> loadMore() async {
    if (!state.hasNext || state.isLoadingMore || state.after == null) return;
    emit(state.copyWith(isLoadingMore: true, clearMessage: true));
    try {
      final page = await _repository.getFeed(after: state.after);
      final existingIds = state.posts.map((item) => item.postId).toSet();
      final posts = <SocialPost>[
        ...state.posts,
        ...page.items.where((item) => existingIds.add(item.postId)),
      ];
      emit(state.copyWith(
        posts: posts,
        hasNext: page.hasNext,
        after: page.after,
        isLoadingMore: false,
      ));
      await _repository.saveCachedFeed(_userId, posts);
    } on ApiException catch (error) {
      emit(state.copyWith(isLoadingMore: false, message: error.message));
    } on Object {
      emit(state.copyWith(
        isLoadingMore: false,
        message: 'Không thể tải thêm bài viết.',
      ));
    }
  }

  Future<void> toggleLike(int postId) async {
    final index = state.posts.indexWhere((item) => item.postId == postId);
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
      await _repository.saveCachedFeed(_userId, state.posts);
    } on Object {
      _replace(index, current);
      await _repository.saveCachedFeed(_userId, state.posts);
      emit(state.copyWith(message: 'Không thể cập nhật lượt thích.'));
    }
  }

  Future<void> removePost(int postId) async {
    emit(state.copyWith(
      posts: state.posts.where((item) => item.postId != postId).toList(),
    ));
    await _repository.saveCachedFeed(_userId, state.posts);
  }

  Future<void> deletePost(int postId) async {
    try {
      await _repository.deletePost(postId);
      await removePost(postId);
      emit(state.copyWith(message: 'Đã xóa bài viết.'));
    } on ApiException catch (error) {
      emit(state.copyWith(message: error.message));
    } on Object {
      emit(state.copyWith(message: 'Không thể xóa bài viết.'));
    }
  }

  void _replace(int index, SocialPost post) {
    final posts = List<SocialPost>.of(state.posts);
    posts[index] = post;
    emit(state.copyWith(posts: posts, clearMessage: true));
  }

  void consumeMessage() => emit(state.copyWith(clearMessage: true));
}
