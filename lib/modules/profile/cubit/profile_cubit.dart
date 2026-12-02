import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/error_response.dart';
import '../model/profile_media_upload.dart';
import '../model/update_profile_request.dart';
import '../model/user_profile.dart';
import '../repository/user_repository.dart';
import '../../relationship/repository/relationship_repository.dart';
import 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._repository, this._relationshipRepository)
      : super(const ProfileState());

  final UserRepository _repository;
  final RelationshipRepository _relationshipRepository;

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

  Future<void> uploadProfileImage({
    required Uint8List bytes,
    required String fileName,
    required ProfileMediaPurpose purpose,
  }) async {
    final action = purpose == ProfileMediaPurpose.avatar
        ? ProfileAction.uploadAvatar
        : ProfileAction.uploadCover;
    final validationMessage = _validateProfileImage(bytes, fileName);
    if (validationMessage != null) {
      _emitActionFailure(action, validationMessage);
      return;
    }

    emit(
      state.copyWith(
        action: action,
        actionStatus: ProfileActionStatus.loading,
        clearMessage: true,
        clearUploadedMediaUrl: true,
      ),
    );
    try {
      final result = await _repository.uploadProfileImage(
        bytes: bytes,
        fileName: fileName,
        purpose: purpose,
      );
      emit(
        state.copyWith(
          action: action,
          actionStatus: ProfileActionStatus.success,
          uploadedMediaUrl: result.url,
          message: purpose == ProfileMediaPurpose.avatar
              ? 'Đã tải ảnh đại diện lên.'
              : 'Đã tải ảnh bìa lên.',
        ),
      );
    } on ApiException catch (error) {
      _emitActionFailure(action, error.message);
    } on Object {
      _emitActionFailure(action, 'Không thể tải ảnh lên. Vui lòng thử lại.');
    }
  }

  String? _validateProfileImage(Uint8List bytes, String fileName) {
    if (bytes.isEmpty) {
      return 'Tệp ảnh không có dữ liệu.';
    }
    if (bytes.lengthInBytes > AppConstants.maxImageBytes) {
      return 'Ảnh không được vượt quá 4 MB.';
    }
    final extension = fileName.split('.').last.toLowerCase();
    if (extension == 'gif' || _hasAnimatedImageSignature(bytes)) {
      return 'Ứng dụng không hỗ trợ ảnh động.';
    }
    const supportedExtensions = <String>{
      'jpg',
      'jpeg',
      'png',
      'webp',
      'heic',
      'heif',
    };
    if (!supportedExtensions.contains(extension)) {
      return 'Định dạng ảnh không được hỗ trợ.';
    }
    return null;
  }

  bool _hasAnimatedImageSignature(Uint8List bytes) {
    final signature = String.fromCharCodes(
      bytes.take(bytes.lengthInBytes < 24 ? bytes.lengthInBytes : 24),
    );
    if (signature.startsWith('GIF87a') || signature.startsWith('GIF89a')) {
      return true;
    }
    if (signature.startsWith('RIFF') &&
        signature.contains('WEBP') &&
        _containsAscii(bytes, 'ANIM')) {
      return true;
    }
    return signature.startsWith('\u0089PNG') && _containsAscii(bytes, 'acTL');
  }

  bool _containsAscii(Uint8List bytes, String value) {
    final pattern = value.codeUnits;
    for (var index = 0;
        index <= bytes.lengthInBytes - pattern.length;
        index++) {
      var matches = true;
      for (var offset = 0; offset < pattern.length; offset++) {
        if (bytes[index + offset] != pattern[offset]) {
          matches = false;
          break;
        }
      }
      if (matches) {
        return true;
      }
    }
    return false;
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

  Future<void> follow(int userId) {
    return _runRelationshipAction(
      userId: userId,
      action: ProfileAction.follow,
      successMessage: 'Đã theo dõi người dùng.',
      request: () => _relationshipRepository.follow(userId),
    );
  }

  Future<void> unfollow(int userId) {
    return _runRelationshipAction(
      userId: userId,
      action: ProfileAction.unfollow,
      successMessage: 'Đã bỏ theo dõi người dùng.',
      request: () => _relationshipRepository.unfollow(userId),
    );
  }

  Future<void> block(int userId) async {
    emit(
      state.copyWith(
        action: ProfileAction.block,
        actionStatus: ProfileActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      await _relationshipRepository.block(userId);
      emit(
        state.copyWith(
          action: ProfileAction.block,
          actionStatus: ProfileActionStatus.success,
          friendRequestDirection: FriendRequestDirection.none,
          isBlocked: true,
          clearProfile: true,
          message: 'Đã chặn người dùng.',
        ),
      );
    } on ApiException catch (error) {
      _emitActionFailure(ProfileAction.block, error.message);
    } on Object {
      _emitActionFailure(ProfileAction.block, 'Không thể chặn người dùng.');
    }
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
        clearUploadedMediaUrl: true,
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
