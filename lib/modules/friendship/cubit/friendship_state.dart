import 'package:equatable/equatable.dart';

import '../model/friendship_models.dart';

enum FriendshipStatus { initial, loading, success, failure }

class FriendshipState extends Equatable {
  const FriendshipState({
    this.status = FriendshipStatus.initial,
    this.friends = const <FriendUser>[],
    this.received = const <FriendRequestItem>[],
    this.sent = const <FriendRequestItem>[],
    this.busyUserId,
    this.message,
  });

  final FriendshipStatus status;
  final List<FriendUser> friends;
  final List<FriendRequestItem> received;
  final List<FriendRequestItem> sent;
  final int? busyUserId;
  final String? message;

  FriendshipState copyWith({
    FriendshipStatus? status,
    List<FriendUser>? friends,
    List<FriendRequestItem>? received,
    List<FriendRequestItem>? sent,
    int? busyUserId,
    String? message,
    bool clearBusy = false,
    bool clearMessage = false,
  }) {
    return FriendshipState(
      status: status ?? this.status,
      friends: friends ?? this.friends,
      received: received ?? this.received,
      sent: sent ?? this.sent,
      busyUserId: clearBusy ? null : busyUserId ?? this.busyUserId,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[status, friends, received, sent, busyUserId, message];
}
