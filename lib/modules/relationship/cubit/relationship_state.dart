import 'package:equatable/equatable.dart';

import '../model/relationship_models.dart';

enum RelationshipStatus { initial, loading, success, failure }

enum RelationshipListKind { followers, following, blocked }

class RelationshipState extends Equatable {
  const RelationshipState({
    this.status = RelationshipStatus.initial,
    this.followers = const <RelationshipUser>[],
    this.following = const <RelationshipUser>[],
    this.blocked = const <RelationshipUser>[],
    this.followersHasNext = false,
    this.followingHasNext = false,
    this.blockedHasNext = false,
    this.followersCursor,
    this.followingCursor,
    this.blockedCursor,
    this.followersTotal = 0,
    this.followingTotal = 0,
    this.blockedTotal = 0,
    this.loadingMore,
    this.busyUserId,
    this.message,
    this.actionSucceeded = false,
  });

  final RelationshipStatus status;
  final List<RelationshipUser> followers;
  final List<RelationshipUser> following;
  final List<RelationshipUser> blocked;
  final bool followersHasNext;
  final bool followingHasNext;
  final bool blockedHasNext;
  final String? followersCursor;
  final String? followingCursor;
  final String? blockedCursor;
  final int followersTotal;
  final int followingTotal;
  final int blockedTotal;
  final RelationshipListKind? loadingMore;
  final int? busyUserId;
  final String? message;
  final bool actionSucceeded;

  RelationshipState copyWith({
    RelationshipStatus? status,
    List<RelationshipUser>? followers,
    List<RelationshipUser>? following,
    List<RelationshipUser>? blocked,
    bool? followersHasNext,
    bool? followingHasNext,
    bool? blockedHasNext,
    String? followersCursor,
    String? followingCursor,
    String? blockedCursor,
    int? followersTotal,
    int? followingTotal,
    int? blockedTotal,
    RelationshipListKind? loadingMore,
    int? busyUserId,
    String? message,
    bool? actionSucceeded,
    bool clearLoadingMore = false,
    bool clearBusyUser = false,
    bool clearMessage = false,
  }) {
    return RelationshipState(
      status: status ?? this.status,
      followers: followers ?? this.followers,
      following: following ?? this.following,
      blocked: blocked ?? this.blocked,
      followersHasNext: followersHasNext ?? this.followersHasNext,
      followingHasNext: followingHasNext ?? this.followingHasNext,
      blockedHasNext: blockedHasNext ?? this.blockedHasNext,
      followersCursor: followersCursor ?? this.followersCursor,
      followingCursor: followingCursor ?? this.followingCursor,
      blockedCursor: blockedCursor ?? this.blockedCursor,
      followersTotal: followersTotal ?? this.followersTotal,
      followingTotal: followingTotal ?? this.followingTotal,
      blockedTotal: blockedTotal ?? this.blockedTotal,
      loadingMore: clearLoadingMore ? null : loadingMore ?? this.loadingMore,
      busyUserId: clearBusyUser ? null : busyUserId ?? this.busyUserId,
      message: clearMessage ? null : message ?? this.message,
      actionSucceeded: actionSucceeded ?? this.actionSucceeded,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        followers,
        following,
        blocked,
        followersHasNext,
        followingHasNext,
        blockedHasNext,
        followersCursor,
        followingCursor,
        blockedCursor,
        followersTotal,
        followingTotal,
        blockedTotal,
        loadingMore,
        busyUserId,
        message,
        actionSucceeded,
      ];
}
