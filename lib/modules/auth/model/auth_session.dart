import 'package:equatable/equatable.dart';

class AuthSession extends Equatable {
  const AuthSession({
    required this.userId,
    required this.username,
    required this.role,
    required this.accessToken,
    required this.refreshToken,
    required this.verified,
    required this.profileCompleted,
    required this.tokenType,
    required this.accountState,
    this.avatarUrl,
    this.coverUrl,
    this.frameUrl,
  });

  final int userId;
  final String username;
  final String role;
  final String accessToken;
  final String refreshToken;
  final String? avatarUrl;
  final String? coverUrl;
  final String? frameUrl;
  final bool verified;
  final bool profileCompleted;
  final String tokenType;
  final String accountState;

  bool get requiresPasswordChange => accountState == 'PASSWORD_CHANGE_REQUIRED';
  bool get requiresEmailVerification =>
      accountState == 'EMAIL_VERIFICATION_REQUIRED';

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      userId: _asInt(json['user_id']),
      username: json['username']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      accessToken: json['access_token']?.toString() ?? '',
      refreshToken: json['refresh_token']?.toString() ?? '',
      avatarUrl: _nullableString(json['avatar_url']),
      coverUrl: _nullableString(json['cover_url']),
      frameUrl: _nullableString(json['frame_url']),
      verified: json['verified'] == true,
      profileCompleted: json['profile_completed'] == true,
      tokenType: json['token_type']?.toString() ?? '',
      accountState: json['account_state']?.toString() ?? '',
    );
  }

  factory AuthSession.fromProfile({
    required Map<String, dynamic> profile,
    required String accessToken,
    required String refreshToken,
  }) {
    return AuthSession(
      userId: _asInt(profile['user_id'] ?? profile['id']),
      username:
          profile['username']?.toString() ?? profile['email']?.toString() ?? '',
      role: profile['role']?.toString() ?? '',
      accessToken: accessToken,
      refreshToken: refreshToken,
      avatarUrl: _nullableString(profile['avatar_url']),
      coverUrl: _nullableString(profile['cover_url']),
      frameUrl: _nullableString(profile['frame_url']),
      verified: profile['verified'] == true,
      profileCompleted: profile['profile_completed'] == true,
      tokenType: profile['token_type']?.toString() ?? 'ACCESS',
      accountState: profile['account_state']?.toString() ?? 'ACTIVE',
    );
  }

  Map<String, dynamic> toSessionProfileJson() => <String, dynamic>{
        'user_id': userId,
        'username': username,
        'role': role,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
        if (coverUrl != null) 'cover_url': coverUrl,
        if (frameUrl != null) 'frame_url': frameUrl,
        'verified': verified,
        'profile_completed': profileCompleted,
        'token_type': tokenType,
        'account_state': accountState,
      };

  static int _asInt(Object? value) {
    if (value is int) {
      return value;
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String? _nullableString(Object? value) {
    final parsed = value?.toString();
    return parsed?.isNotEmpty == true ? parsed : null;
  }

  @override
  List<Object?> get props => <Object?>[
        userId,
        username,
        role,
        accessToken,
        refreshToken,
        avatarUrl,
        coverUrl,
        frameUrl,
        verified,
        profileCompleted,
        tokenType,
        accountState,
      ];
}
