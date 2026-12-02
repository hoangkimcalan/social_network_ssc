import 'package:equatable/equatable.dart';

class BadgeDefinition extends Equatable {
  const BadgeDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.tier,
    required this.triggerEvent,
    required this.criteria,
    required this.totalEarnedUsers,
    required this.active,
    this.iconUrl,
    this.createdAt,
  });

  final int id;
  final String name;
  final String description;
  final String tier;
  final String triggerEvent;
  final String? iconUrl;
  final Map<String, dynamic> criteria;
  final int totalEarnedUsers;
  final bool active;
  final DateTime? createdAt;

  factory BadgeDefinition.fromJson(Map<String, dynamic> json) =>
      BadgeDefinition(
        id: _asInt(json['badge_id']),
        name: json['name']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        tier: json['badge_tier']?.toString() ?? '',
        triggerEvent: json['badge_trigger_event']?.toString() ?? '',
        iconUrl: _nullableString(json['icon_url']),
        criteria: _asMap(json['criteria']),
        totalEarnedUsers: _asInt(json['total_earned_users']),
        active: json['active'] == true,
        createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      );

  @override
  List<Object?> get props => <Object?>[
        id,
        name,
        description,
        tier,
        triggerEvent,
        iconUrl,
        criteria,
        totalEarnedUsers,
        active,
        createdAt,
      ];
}

class EarnedBadge extends Equatable {
  const EarnedBadge({
    required this.id,
    required this.name,
    required this.description,
    required this.tier,
    required this.active,
    this.iconUrl,
    this.earnedAt,
  });

  final int id;
  final String name;
  final String description;
  final String tier;
  final String? iconUrl;
  final DateTime? earnedAt;
  final bool active;

  factory EarnedBadge.fromJson(Map<String, dynamic> json) => EarnedBadge(
        id: _asInt(json['badge_id']),
        name: json['name']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        tier: json['badge_tier']?.toString() ?? '',
        iconUrl: _nullableString(json['icon_url']),
        earnedAt: DateTime.tryParse(json['earned_at']?.toString() ?? ''),
        active: json['active'] == true,
      );

  @override
  List<Object?> get props =>
      <Object?>[id, name, description, tier, iconUrl, earnedAt, active];
}

class BadgeAccount extends Equatable {
  const BadgeAccount({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.role,
  });

  final int userId;
  final String fullName;
  final String email;
  final String role;

  factory BadgeAccount.fromJson(Map<String, dynamic> json) => BadgeAccount(
        userId: _asInt(json['user_id']),
        fullName: json['full_name']?.toString() ?? '',
        email: json['email']?.toString() ?? '',
        role: json['role']?.toString() ?? '',
      );

  @override
  List<Object> get props => <Object>[userId, fullName, email, role];
}

class BadgeAccountPage extends Equatable {
  const BadgeAccountPage({
    required this.items,
    required this.hasNext,
    this.after,
  });

  final List<BadgeAccount> items;
  final bool hasNext;
  final int? after;

  factory BadgeAccountPage.fromJson(Map<String, dynamic> json) {
    final pagination = _asMap(json['pagination']);
    return BadgeAccountPage(
      items: _mapList(json['items'], BadgeAccount.fromJson),
      hasNext: pagination['has_next'] == true,
      after: _nullableInt(pagination['after']),
    );
  }

  @override
  List<Object?> get props => <Object?>[items, hasNext, after];
}

class SaveBadgeRequest extends Equatable {
  const SaveBadgeRequest({
    required this.name,
    required this.description,
    required this.tier,
    required this.triggerEvent,
    required this.criteria,
    this.iconUrl,
    this.active,
  });

  final String name;
  final String description;
  final String tier;
  final String triggerEvent;
  final Map<String, dynamic> criteria;
  final String? iconUrl;
  final bool? active;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name.trim(),
        if (description.trim().isNotEmpty) 'description': description.trim(),
        'badge_tier': tier,
        'badge_trigger_event': triggerEvent,
        if (iconUrl?.trim().isNotEmpty == true) 'icon_url': iconUrl!.trim(),
        'criteria': criteria,
        if (active != null) 'active': active,
      };

  @override
  List<Object?> get props => <Object?>[
        name,
        description,
        tier,
        triggerEvent,
        criteria,
        iconUrl,
        active,
      ];
}

abstract final class BadgeCriteriaFactory {
  static Map<String, dynamic> counter({
    required int threshold,
    String targetRole = 'ALL',
  }) =>
      <String, dynamic>{
        'type': 'COUNTER_THRESHOLD',
        'threshold': threshold,
        'target_role': targetRole,
      };

  static Map<String, dynamic> streak(int days) => <String, dynamic>{
        'type': 'STREAK',
        'streak_days': days,
      };

  static Map<String, dynamic> subjectMastery({
    required int subjectId,
    required int approvedQuestions,
  }) =>
      <String, dynamic>{
        'type': 'SUBJECT_MASTERY',
        'subject_id': subjectId,
        'approved_questions_count': approvedQuestions,
      };

  static Map<String, dynamic> leaderboard({
    required int rank,
    String period = 'SEMESTER',
  }) =>
      <String, dynamic>{
        'type': 'LEADERBOARD_RANK',
        'target_rank': rank,
        'period': period,
      };

  static Map<String, dynamic> manual(String description) => <String, dynamic>{
        'type': 'MANUAL_GRANT',
        if (description.trim().isNotEmpty) 'description': description.trim(),
      };
}

Map<String, dynamic> _asMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<T> _mapList<T>(Object? value, T Function(Map<String, dynamic>) parser) {
  if (value is! List) return <T>[];
  return value
      .whereType<Map>()
      .map((item) => parser(Map<String, dynamic>.from(item)))
      .toList(growable: false);
}

int _asInt(Object? value) =>
    value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;

int? _nullableInt(Object? value) {
  if (value == null) return null;
  return value is num ? value.toInt() : int.tryParse(value.toString());
}

String? _nullableString(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}
