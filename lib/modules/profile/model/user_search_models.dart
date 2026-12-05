import 'package:equatable/equatable.dart';

class UserSearchResult extends Equatable {
  const UserSearchResult({
    required this.userId,
    required this.fullName,
    required this.role,
    this.email,
    this.studentLecturerCode,
    this.avatarUrl,
  });

  final int userId;
  final String fullName;
  final String role;
  final String? email;
  final String? studentLecturerCode;
  final String? avatarUrl;

  factory UserSearchResult.fromJson(Map<String, dynamic> json) {
    final fullName = json['full_name']?.toString().trim() ?? '';
    return UserSearchResult(
      userId: _asInt(json['user_id'] ?? json['id']),
      fullName: fullName.isEmpty ? 'Người dùng' : fullName,
      role: json['role']?.toString().toUpperCase() ?? '',
      email: _nullableString(json['email']),
      studentLecturerCode: _nullableString(json['student_lecturer_code']),
      avatarUrl: _nullableString(json['avatar_url']),
    );
  }

  String get roleLabel => switch (role) {
        'STUDENT' => 'Sinh viên',
        'LECTURER' => 'Giảng viên',
        'ADMIN' => 'Quản trị viên',
        _ => 'Người dùng',
      };

  static int _asInt(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String? _nullableString(Object? value) {
    final parsed = value?.toString().trim() ?? '';
    return parsed.isEmpty ? null : parsed;
  }

  @override
  List<Object?> get props => <Object?>[
        userId,
        fullName,
        role,
        email,
        studentLecturerCode,
        avatarUrl,
      ];
}

class UserSearchPage {
  const UserSearchPage({
    required this.items,
    required this.hasNext,
    this.nextAfter,
  });

  final List<UserSearchResult> items;
  final bool hasNext;
  final int? nextAfter;

  factory UserSearchPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final rawPagination = json['pagination'];
    final pagination = rawPagination is Map
        ? Map<String, dynamic>.from(rawPagination)
        : const <String, dynamic>{};
    final rawAfter = pagination['after'];
    final after = rawAfter is num
        ? rawAfter.toInt()
        : int.tryParse(rawAfter?.toString() ?? '');

    return UserSearchPage(
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .where((item) => item['type']?.toString().toUpperCase() == 'USER')
              .map((item) => item['user'])
              .whereType<Map>()
              .map((user) => UserSearchResult.fromJson(
                    Map<String, dynamic>.from(user),
                  ))
              .where((user) => user.userId > 0)
              .toList(growable: false)
          : const <UserSearchResult>[],
      hasNext: pagination['has_next'] == true,
      nextAfter: after != null && after > 0 ? after : null,
    );
  }
}
