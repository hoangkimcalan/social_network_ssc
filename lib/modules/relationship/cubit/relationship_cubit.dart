import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/relationship_models.dart';
import '../repository/relationship_repository.dart';
import 'relationship_state.dart';

class RelationshipCubit extends Cubit<RelationshipState> {
  RelationshipCubit(this._repository) : super(const RelationshipState());

  final RelationshipRepository _repository;

  Future<void> loadFollows() async {
    emit(state.copyWith(
      status: RelationshipStatus.loading,
      clearMessage: true,
      actionSucceeded: false,
    ));
    try {
      final pages =
          await Future.wait<RelationshipPage>(<Future<RelationshipPage>>[
        _repository.getFollowers(),
        _repository.getFollowing(),
      ]);
      final followers = pages[0];
      final following = pages[1];
      emit(RelationshipState(
        status: RelationshipStatus.success,
        followers: followers.items,
        following: following.items,
        followersHasNext: followers.hasNext,
        followingHasNext: following.hasNext,
        followersCursor: followers.nextCursor,
        followingCursor: following.nextCursor,
        followersTotal: followers.total,
        followingTotal: following.total,
      ));
    } on ApiException catch (error) {
      _emitLoadFailure(error.message);
    } on Object {
      _emitLoadFailure('Không thể tải danh sách theo dõi.');
    }
  }

  Future<void> loadBlockedUsers() async {
    emit(state.copyWith(
      status: RelationshipStatus.loading,
      clearMessage: true,
      actionSucceeded: false,
    ));
    try {
      final page = await _repository.getBlockedUsers();
      emit(RelationshipState(
        status: RelationshipStatus.success,
        blocked: page.items,
        blockedHasNext: page.hasNext,
        blockedCursor: page.nextCursor,
        blockedTotal: page.total,
      ));
    } on ApiException catch (error) {
      _emitLoadFailure(error.message);
    } on Object {
      _emitLoadFailure('Không thể tải danh sách đã chặn.');
    }
  }

  Future<void> loadMore(RelationshipListKind kind) async {
    if (state.loadingMore != null || !_hasNext(kind)) return;
    final cursor = _cursor(kind);
    if (cursor?.isNotEmpty != true) return;

    emit(state.copyWith(loadingMore: kind, clearMessage: true));
    try {
      final page = switch (kind) {
        RelationshipListKind.followers =>
          await _repository.getFollowers(cursor: cursor),
        RelationshipListKind.following =>
          await _repository.getFollowing(cursor: cursor),
        RelationshipListKind.blocked =>
          await _repository.getBlockedUsers(cursor: cursor),
      };
      _appendPage(kind, page);
    } on ApiException catch (error) {
      emit(state.copyWith(
        clearLoadingMore: true,
        message: error.message,
        actionSucceeded: false,
      ));
    } on Object {
      emit(state.copyWith(
        clearLoadingMore: true,
        message: 'Không thể tải thêm dữ liệu.',
        actionSucceeded: false,
      ));
    }
  }

  Future<void> follow(int userId) => _runFollowAction(
        userId,
        _repository.follow,
        'Đã theo dõi người dùng.',
      );

  Future<void> unfollow(int userId) => _runFollowAction(
        userId,
        _repository.unfollow,
        'Đã bỏ theo dõi người dùng.',
      );

  Future<void> unblock(int userId) async {
    if (state.busyUserId != null) return;
    emit(state.copyWith(
      busyUserId: userId,
      clearMessage: true,
      actionSucceeded: false,
    ));
    try {
      await _repository.unblock(userId);
      emit(state.copyWith(
        blocked: state.blocked
            .where((user) => user.userId != userId)
            .toList(growable: false),
        blockedTotal: state.blockedTotal > 0 ? state.blockedTotal - 1 : 0,
        clearBusyUser: true,
        message: 'Đã bỏ chặn người dùng.',
        actionSucceeded: true,
      ));
    } on ApiException catch (error) {
      _emitActionFailure(error.message);
    } on Object {
      _emitActionFailure('Không thể bỏ chặn người dùng.');
    }
  }

  Future<void> _runFollowAction(
    int userId,
    Future<void> Function(int) request,
    String successMessage,
  ) async {
    if (state.busyUserId != null) return;
    emit(state.copyWith(
      busyUserId: userId,
      clearMessage: true,
      actionSucceeded: false,
    ));
    try {
      await request(userId);
      await loadFollows();
      emit(state.copyWith(
        clearBusyUser: true,
        message: successMessage,
        actionSucceeded: true,
      ));
    } on ApiException catch (error) {
      _emitActionFailure(error.message);
    } on Object {
      _emitActionFailure('Không thể cập nhật trạng thái theo dõi.');
    }
  }

  void consumeMessage() => emit(state.copyWith(
        clearMessage: true,
        actionSucceeded: false,
      ));

  void _emitLoadFailure(String message) {
    emit(state.copyWith(
      status: RelationshipStatus.failure,
      message: message,
      actionSucceeded: false,
    ));
  }

  void _emitActionFailure(String message) {
    emit(state.copyWith(
      clearBusyUser: true,
      message: message,
      actionSucceeded: false,
    ));
  }

  bool _hasNext(RelationshipListKind kind) => switch (kind) {
        RelationshipListKind.followers => state.followersHasNext,
        RelationshipListKind.following => state.followingHasNext,
        RelationshipListKind.blocked => state.blockedHasNext,
      };

  String? _cursor(RelationshipListKind kind) => switch (kind) {
        RelationshipListKind.followers => state.followersCursor,
        RelationshipListKind.following => state.followingCursor,
        RelationshipListKind.blocked => state.blockedCursor,
      };

  void _appendPage(RelationshipListKind kind, RelationshipPage page) {
    switch (kind) {
      case RelationshipListKind.followers:
        emit(state.copyWith(
          followers: _merge(state.followers, page.items),
          followersHasNext: page.hasNext,
          followersCursor: page.nextCursor,
          followersTotal: page.total,
          clearLoadingMore: true,
        ));
      case RelationshipListKind.following:
        emit(state.copyWith(
          following: _merge(state.following, page.items),
          followingHasNext: page.hasNext,
          followingCursor: page.nextCursor,
          followingTotal: page.total,
          clearLoadingMore: true,
        ));
      case RelationshipListKind.blocked:
        emit(state.copyWith(
          blocked: _merge(state.blocked, page.items),
          blockedHasNext: page.hasNext,
          blockedCursor: page.nextCursor,
          blockedTotal: page.total,
          clearLoadingMore: true,
        ));
    }
  }

  List<RelationshipUser> _merge(
    List<RelationshipUser> current,
    List<RelationshipUser> incoming,
  ) {
    final byId = <int, RelationshipUser>{
      for (final user in current) user.userId: user,
      for (final user in incoming) user.userId: user,
    };
    return byId.values.toList(growable: false);
  }
}
