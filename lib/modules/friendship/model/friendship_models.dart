import 'package:equatable/equatable.dart';

int _int(Object? value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

class FriendUser extends Equatable {
  const FriendUser({
    required this.userId,
    required this.fullName,
    required this.mutualFriends,
    this.avatarUrl,
  });

  final int userId;
  final String fullName;
  final String? avatarUrl;
  final int mutualFriends;

  factory FriendUser.fromJson(Map<String, dynamic> json) => FriendUser(
        userId: _int(json['user_id']),
        fullName: json['full_name']?.toString() ?? 'Người dùng',
        avatarUrl: json['avatar_url']?.toString(),
        mutualFriends: _int(json['mutual_friends_count']),
      );

  @override
  List<Object?> get props =>
      <Object?>[userId, fullName, avatarUrl, mutualFriends];
}

class FriendRequestItem extends Equatable {
  const FriendRequestItem({required this.user, required this.isIncoming});

  final FriendUser user;
  final bool isIncoming;

  factory FriendRequestItem.fromJson(
    Map<String, dynamic> json, {
    required bool incoming,
  }) {
    final party = json[incoming ? 'requester' : 'receiver'];
    final partyJson = party is Map
        ? Map<String, dynamic>.from(party)
        : const <String, dynamic>{};
    return FriendRequestItem(
      user: FriendUser.fromJson(<String, dynamic>{
        ...partyJson,
        'mutual_friends_count': json['mutual_friends_count'],
      }),
      isIncoming: incoming,
    );
  }

  @override
  List<Object> get props => <Object>[user, isIncoming];
}
