import 'package:equatable/equatable.dart';

import '../model/user_profile.dart';

enum ProfileStatus { initial, loading, success, empty, failure }

enum ProfileAction {
  none,
  update,
  uploadAvatar,
  uploadCover,
  sendFriendRequest,
  cancelFriendRequest,
  acceptFriendRequest,
  declineFriendRequest,
  unfriend,
  follow,
  unfollow,
  block,
}

enum ProfileActionStatus { idle, loading, success, failure }

class ProfileState extends Equatable {
  const ProfileState({
    this.status = ProfileStatus.initial,
    this.profile,
    this.message,
    this.action = ProfileAction.none,
    this.actionStatus = ProfileActionStatus.idle,
    this.friendRequestDirection = FriendRequestDirection.none,
    this.uploadedMediaUrl,
    this.isBlocked = false,
  });

  final ProfileStatus status;
  final UserProfile? profile;
  final String? message;
  final ProfileAction action;
  final ProfileActionStatus actionStatus;
  final FriendRequestDirection friendRequestDirection;
  final String? uploadedMediaUrl;
  final bool isBlocked;

  ProfileState copyWith({
    ProfileStatus? status,
    UserProfile? profile,
    String? message,
    ProfileAction? action,
    ProfileActionStatus? actionStatus,
    FriendRequestDirection? friendRequestDirection,
    String? uploadedMediaUrl,
    bool? isBlocked,
    bool clearMessage = false,
    bool clearProfile = false,
    bool clearUploadedMediaUrl = false,
  }) {
    return ProfileState(
      status: status ?? this.status,
      profile: clearProfile ? null : profile ?? this.profile,
      message: clearMessage ? null : message ?? this.message,
      action: action ?? this.action,
      actionStatus: actionStatus ?? this.actionStatus,
      friendRequestDirection:
          friendRequestDirection ?? this.friendRequestDirection,
      uploadedMediaUrl: clearUploadedMediaUrl
          ? null
          : uploadedMediaUrl ?? this.uploadedMediaUrl,
      isBlocked: isBlocked ?? this.isBlocked,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        profile,
        message,
        action,
        actionStatus,
        friendRequestDirection,
        uploadedMediaUrl,
        isBlocked,
      ];
}
