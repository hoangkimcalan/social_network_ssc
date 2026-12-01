import 'package:equatable/equatable.dart';

enum FriendRequestDirection { none, sent, received, unknown }

class UserRelationship extends Equatable {
  const UserRelationship({
    required this.isFriend,
    required this.isFollowing,
    required this.isFollowed,
    required this.friendRequestStatus,
  });

  final bool isFriend;
  final bool isFollowing;
  final bool isFollowed;
  final String friendRequestStatus;

  factory UserRelationship.fromJson(Map<String, dynamic> json) {
    return UserRelationship(
      isFriend: json['is_friend'] == true,
      isFollowing: json['is_following'] == true,
      isFollowed: json['is_followed'] == true,
      friendRequestStatus: json['friend_request_status']?.toString() ?? 'NONE',
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isFriend,
        isFollowing,
        isFollowed,
        friendRequestStatus,
      ];
}

class UserProfile extends Equatable {
  const UserProfile({
    required this.userId,
    required this.email,
    required this.fullName,
    required this.role,
    required this.profileCompleted,
    required this.verified,
    required this.totalProposedQuestions,
    required this.gamificationPoints,
    required this.badgesCount,
    required this.friendsCount,
    required this.followersCount,
    required this.followingCount,
    this.avatarUrl,
    this.coverUrl,
    this.frameUrl,
    this.gender,
    this.dateOfBirth,
    this.bio,
    this.schoolFaculty,
    this.major,
    this.className,
    this.studentLecturerCode,
    this.timezone,
    this.createdAt,
    this.relationship,
  });

  final int userId;
  final String email;
  final String fullName;
  final String role;
  final String? avatarUrl;
  final String? coverUrl;
  final String? frameUrl;
  final String? gender;
  final String? dateOfBirth;
  final String? bio;
  final String? schoolFaculty;
  final String? major;
  final String? className;
  final String? studentLecturerCode;
  final String? timezone;
  final bool profileCompleted;
  final bool verified;
  final int totalProposedQuestions;
  final double gamificationPoints;
  final int badgesCount;
  final int friendsCount;
  final int followersCount;
  final int followingCount;
  final String? createdAt;
  final UserRelationship? relationship;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final relationshipJson = json['relationships'];
    return UserProfile(
      userId: _asInt(json['user_id'] ?? json['id']),
      email: json['email']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      avatarUrl: _nullableString(json['avatar_url']),
      coverUrl: _nullableString(json['cover_url']),
      frameUrl: _nullableString(json['frame_url']),
      gender: _nullableString(json['gender']),
      dateOfBirth: _nullableString(json['date_of_birth']),
      bio: _nullableString(json['bio']),
      schoolFaculty: _nullableString(json['school_faculty'] ?? json['faculty']),
      major: _nullableString(json['major']),
      className: _nullableString(json['class_name']),
      studentLecturerCode: _nullableString(
        json['student_lecturer_code'] ?? json['code'],
      ),
      timezone: _nullableString(json['timezone']),
      profileCompleted: json['profile_completed'] == true,
      verified: json['verified'] == true,
      totalProposedQuestions: _asInt(json['total_proposed_questions']),
      gamificationPoints: _asDouble(json['gamification_points']),
      badgesCount: _asInt(json['badges_count']),
      friendsCount: _asInt(json['friends_count']),
      followersCount: _asInt(json['followers_count']),
      followingCount: _asInt(json['following_count']),
      createdAt: _nullableString(json['created_at']),
      relationship: relationshipJson is Map
          ? UserRelationship.fromJson(
              Map<String, dynamic>.from(relationshipJson),
            )
          : null,
    );
  }

  static int _asInt(Object? value) {
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double _asDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String? _nullableString(Object? value) {
    final parsed = value?.toString();
    return parsed?.isNotEmpty == true ? parsed : null;
  }

  @override
  List<Object?> get props => <Object?>[
        userId,
        email,
        fullName,
        role,
        avatarUrl,
        coverUrl,
        frameUrl,
        gender,
        dateOfBirth,
        bio,
        schoolFaculty,
        major,
        className,
        studentLecturerCode,
        timezone,
        profileCompleted,
        verified,
        totalProposedQuestions,
        gamificationPoints,
        badgesCount,
        friendsCount,
        followersCount,
        followingCount,
        createdAt,
        relationship,
      ];
}
