import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/update_profile_request.dart';
import '../model/user_profile.dart';
import '../repository/user_repository.dart';
import 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._repository) : super(const ProfileState());

  final UserRepository _repository;

  Future<void> loadCurrentUser() {
    return _load(_repository.getCurrentUser);
  }

  Future<void> loadUserById(int userId) {
    return _load(
      () => _repository.getUserById(userId),
      relationshipUserId: userId,
    );
  }

  Future<void> updateCurrentUser(UpdateProfileRequest request) async {
    emit(
      state.copyWith(
        action: ProfileAction.update,
        actionStatus: ProfileActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      final profile = await _repository.updateCurrentUser(request);
      emit(
        state.copyWith(
          status: ProfileStatus.success,
          profile: profile,
          action: ProfileAction.update,
          actionStatus: ProfileActionStatus.success,
          message: 'Đã cập nhật hồ sơ.',
        ),
      );
    } on ApiException catch (error) {
      _emitActionFailure(ProfileAction.update, error.message);
    } on Object {
      _emitActionFailure(
        ProfileAction.update,
        'Không thể cập nhật hồ sơ. Vui lòng thử lại.',
      );
    }
  }

  Future<void> sendFriendRequest(int userId) {
    return _runRelationshipAction(
      userId: userId,
      action: ProfileAction.sendFriendRequest,
      successMessage: 'Đã gửi lời mời kết bạn.',
      request: () => _repository.sendFriendRequest(userId),
    );
  }

  Future<void> cancelFriendRequest(int userId) {
    return _runRelationshipAction(
      userId: userId,
      action: ProfileAction.cancelFriendRequest,
      successMessage: 'Đã rút lời mời kết bạn.',
      request: () => _repository.cancelFriendRequest(userId),
    );
  }

  Future<void> acceptFriendRequest(int userId) {
    return _runRelationshipAction(
      userId: userId,
      action: ProfileAction.acceptFriendRequest,
      successMessage: 'Đã chấp nhận lời mời kết bạn.',
      request: () => _repository.acceptFriendRequest(userId),
    );
  }

  Future<void> declineFriendRequest(int userId) {
    return _runRelationshipAction(
      userId: userId,
      action: ProfileAction.declineFriendRequest,
      successMessage: 'Đã từ chối lời mời kết bạn.',
      request: () => _repository.declineFriendRequest(userId),
    );
  }

  Future<void> unfriend(int userId) {
    return _runRelationshipAction(
      userId: userId,
      action: ProfileAction.unfriend,
      successMessage: 'Đã hủy kết bạn.',
      request: () => _repository.unfriend(userId),
    );
  }

  Future<void> _runRelationshipAction({
    required int userId,
    required ProfileAction action,
    required String successMessage,
    required Future<void> Function() request,
  }) async {
    emit(
      state.copyWith(
        action: action,
        actionStatus: ProfileActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      await request();
      final profile = await _repository.getUserById(userId);
      final direction = await _resolveDirection(profile, userId);
      emit(
        state.copyWith(
          status: ProfileStatus.success,
          profile: profile,
          action: action,
          actionStatus: ProfileActionStatus.success,
          friendRequestDirection: direction,
          message: successMessage,
        ),
      );
    } on ApiException catch (error) {
      _emitActionFailure(action, error.message);
    } on Object {
      _emitActionFailure(action, 'Không thể cập nhật quan hệ bạn bè.');
    }
  }

  void _emitActionFailure(ProfileAction action, String message) {
    emit(
      state.copyWith(
        action: action,
        actionStatus: ProfileActionStatus.failure,
        message: message,
      ),
    );
  }

  void consumeAction() {
    emit(
      state.copyWith(
        action: ProfileAction.none,
        actionStatus: ProfileActionStatus.idle,
        clearMessage: true,
      ),
    );
  }

  Future<void> _load(
    Future<UserProfile> Function() loader, {
    int? relationshipUserId,
  }) async {
    emit(const ProfileState(status: ProfileStatus.loading));
    try {
      final profile = await loader();
      final direction = relationshipUserId == null
          ? FriendRequestDirection.none
          : await _resolveDirection(profile, relationshipUserId);
      emit(
        ProfileState(
          status: ProfileStatus.success,
          profile: profile,
          friendRequestDirection: direction,
        ),
      );
    } on ApiException catch (error) {
      emit(
        ProfileState(
          status: ProfileStatus.failure,
          message: error.message,
        ),
      );
    } on Object {
      emit(
        const ProfileState(
          status: ProfileStatus.failure,
          message: 'Không thể tải thông tin người dùng.',
        ),
      );
    }
  }

  Future<FriendRequestDirection> _resolveDirection(
    UserProfile profile,
    int userId,
  ) async {
    final relationship = profile.relationship;
    if (relationship == null ||
        relationship.friendRequestStatus.toUpperCase() != 'PENDING') {
      return FriendRequestDirection.none;
    }
    try {
      return await _repository.getFriendRequestDirection(userId);
    } on Object {
      return FriendRequestDirection.unknown;
    }
  }
}
