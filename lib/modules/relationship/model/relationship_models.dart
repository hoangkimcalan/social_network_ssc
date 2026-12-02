import 'package:equatable/equatable.dart';

int _asInt(Object? value) =>
    value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;

bool _asBool(Object? value) {
  if (value is bool) return value;
  return value?.toString().toLowerCase() == 'true';
}

String? _asNullableString(Object? value) {
  final parsed = value?.toString();
  return parsed?.isNotEmpty == true ? parsed : null;
}

class RelationshipUser extends Equatable {
  const RelationshipUser({
    required this.userId,
    required this.fullName,
    this.avatarUrl,
    this.frameUrl,
    this.role,
    this.schoolFaculty,
    this.code,
    this.isFriend = false,
    this.isFollowing = false,
    this.isFollowingMe = false,
    this.relatedAt,
  });

  final int userId;
  final String fullName;
  final String? avatarUrl;
  final String? frameUrl;
  final String? role;
  final String? schoolFaculty;
  final String? code;
  final bool isFriend;
  final bool isFollowing;
  final bool isFollowingMe;
  final String? relatedAt;

  factory RelationshipUser.fromFollowerJson(Map<String, dynamic> json) {
    return RelationshipUser._fromJson(
      json,
      isFollowing: _asBool(json['following_back']),
      isFollowingMe: true,
      relatedAt: _asNullableString(json['followed_me_at']),
    );
  }

  factory RelationshipUser.fromFollowingJson(Map<String, dynamic> json) {
    return RelationshipUser._fromJson(
      json,
      isFollowing: true,
      isFollowingMe: _asBool(json['following_me']),
      relatedAt: _asNullableString(json['followed_at']),
    );
  }

  factory RelationshipUser.fromBlockedJson(Map<String, dynamic> json) {
    return RelationshipUser._fromJson(
      json,
      relatedAt: _asNullableString(json['blocked_at']),
    );
  }

  factory RelationshipUser._fromJson(
    Map<String, dynamic> json, {
    bool isFollowing = false,
    bool isFollowingMe = false,
    String? relatedAt,
  }) {
    return RelationshipUser(
      userId: _asInt(json['user_id']),
      fullName: json['full_name']?.toString() ?? 'Người dùng',
      avatarUrl: _asNullableString(json['avatar_url']),
      frameUrl: _asNullableString(json['frame_url']),
      role: _asNullableString(json['role']),
      schoolFaculty: _asNullableString(json['school_faculty']),
      code: _asNullableString(json['code']),
      isFriend: _asBool(json['friend']),
      isFollowing: isFollowing,
      isFollowingMe: isFollowingMe,
      relatedAt: relatedAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        userId,
        fullName,
        avatarUrl,
        frameUrl,
        role,
        schoolFaculty,
        code,
        isFriend,
        isFollowing,
        isFollowingMe,
        relatedAt,
      ];
}

class RelationshipPage extends Equatable {
  const RelationshipPage({
    required this.items,
    required this.hasNext,
    this.nextCursor,
    this.total = 0,
  });

  final List<RelationshipUser> items;
  final bool hasNext;
  final String? nextCursor;
  final int total;

  factory RelationshipPage.fromJson(
    Map<String, dynamic> json, {
    required RelationshipUser Function(Map<String, dynamic>) itemParser,
    required String totalKey,
  }) {
    final rawItems = json['items'];
    final pagination = json['pagination'];
    final paginationMap = pagination is Map
        ? Map<String, dynamic>.from(pagination)
        : const <String, dynamic>{};
    return RelationshipPage(
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((item) => itemParser(Map<String, dynamic>.from(item)))
              .where((item) => item.userId > 0)
              .toList(growable: false)
          : const <RelationshipUser>[],
      hasNext: _asBool(paginationMap['has_next']),
      nextCursor: _asNullableString(json['next_cursor']),
      total: _asInt(json[totalKey]),
    );
  }

  @override
  List<Object?> get props => <Object?>[items, hasNext, nextCursor, total];
}
