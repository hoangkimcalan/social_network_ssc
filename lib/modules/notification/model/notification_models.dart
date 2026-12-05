import 'package:equatable/equatable.dart';

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _asDouble(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

bool _asBool(Object? value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  final text = value?.toString().toLowerCase();
  if (text == 'true' || text == '1') return true;
  if (text == 'false' || text == '0') return false;
  return fallback;
}

String? _nullableString(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

Map<String, dynamic>? _asMap(Object? value) {
  return value is Map ? Map<String, dynamic>.from(value) : null;
}

class NotificationActor extends Equatable {
  const NotificationActor({
    required this.userId,
    required this.fullName,
    this.avatarUrl,
    this.frameUrl,
  });

  final int userId;
  final String fullName;
  final String? avatarUrl;
  final String? frameUrl;

  factory NotificationActor.fromJson(Map<String, dynamic> json) {
    return NotificationActor(
      userId: _asInt(json['user_id']),
      fullName: json['full_name']?.toString() ?? '',
      avatarUrl: _nullableString(json['avatar_url']),
      frameUrl: _nullableString(json['frame_url']),
    );
  }

  @override
  List<Object?> get props => <Object?>[userId, fullName, avatarUrl, frameUrl];
}

class NotificationTarget extends Equatable {
  const NotificationTarget({
    required this.type,
    required this.targetId,
    this.url,
  });

  final String type;
  final int targetId;
  final String? url;

  factory NotificationTarget.fromJson(Map<String, dynamic> json) {
    return NotificationTarget(
      type: json['type']?.toString().toUpperCase() ?? '',
      targetId: _asInt(json['target_id']),
      url: _nullableString(json['url']),
    );
  }

  @override
  List<Object?> get props => <Object?>[type, targetId, url];
}

class ConfirmedQuestion extends Equatable {
  const ConfirmedQuestion({
    required this.questionId,
    required this.subjectName,
    required this.questionSnippet,
    required this.points,
  });

  final int questionId;
  final String subjectName;
  final String questionSnippet;
  final double points;

  factory ConfirmedQuestion.fromJson(Map<String, dynamic> json) {
    return ConfirmedQuestion(
      questionId: _asInt(json['question_id']),
      subjectName: json['subject_name']?.toString() ?? '',
      questionSnippet: json['question_snippet']?.toString() ?? '',
      points: _asDouble(json['points']),
    );
  }

  @override
  List<Object> get props => <Object>[
        questionId,
        subjectName,
        questionSnippet,
        points,
      ];
}

class NotificationMetadata extends Equatable {
  const NotificationMetadata({
    this.confirmedQuestions = const <ConfirmedQuestion>[],
    this.raw = const <String, dynamic>{},
  });

  final List<ConfirmedQuestion> confirmedQuestions;
  final Map<String, dynamic> raw;

  factory NotificationMetadata.fromJson(Map<String, dynamic> json) {
    final rawQuestions = json['confirmed_questions'];
    return NotificationMetadata(
      confirmedQuestions: rawQuestions is List
          ? rawQuestions
              .whereType<Map>()
              .map((item) => ConfirmedQuestion.fromJson(
                    Map<String, dynamic>.from(item),
                  ))
              .toList(growable: false)
          : const <ConfirmedQuestion>[],
      raw: Map<String, dynamic>.unmodifiable(json),
    );
  }

  @override
  List<Object> get props => <Object>[confirmedQuestions, raw];
}

class AppNotification extends Equatable {
  const AppNotification({
    required this.notificationId,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.iconUrl,
    this.readAt,
    this.target,
    this.actor,
    this.metadata,
  });

  static const Set<String> knownTypes = <String>{
    'FRIEND_REQUEST',
    'NEW_COMMENT',
    'QUESTION_APPROVED',
    'EARNED_BADGE',
    'BADGE_REVOKED',
    'QUESTION_ERROR_PENALTY',
    'GAME5_SEMESTER_RECAP',
    'LEADERBOARD_HONOR',
    'REPORT_REVIEWED',
    'MODERATION_NOTICE',
  };

  final int notificationId;
  final String type;
  final String title;
  final String body;
  final String? iconUrl;
  final DateTime? readAt;
  final DateTime createdAt;
  final NotificationTarget? target;
  final NotificationActor? actor;
  final NotificationMetadata? metadata;

  bool get isRead => readAt != null;
  bool get hasKnownType => knownTypes.contains(type);

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final target = _asMap(json['target']);
    final actor = _asMap(json['actor']);
    final metadata = _asMap(json['metadata']);
    return AppNotification(
      notificationId: _asInt(json['notification_id']),
      type: json['type']?.toString().toUpperCase() ?? 'UNKNOWN',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      iconUrl: _nullableString(json['icon_url']),
      readAt: DateTime.tryParse(json['read_at']?.toString() ?? ''),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      target: target == null ? null : NotificationTarget.fromJson(target),
      actor: actor == null ? null : NotificationActor.fromJson(actor),
      metadata:
          metadata == null ? null : NotificationMetadata.fromJson(metadata),
    );
  }

  AppNotification markRead(DateTime value) {
    return AppNotification(
      notificationId: notificationId,
      type: type,
      title: title,
      body: body,
      createdAt: createdAt,
      iconUrl: iconUrl,
      readAt: value,
      target: target,
      actor: actor,
      metadata: metadata,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        notificationId,
        type,
        title,
        body,
        iconUrl,
        readAt,
        createdAt,
        target,
        actor,
        metadata,
      ];
}

class NotificationPage extends Equatable {
  const NotificationPage({
    required this.items,
    required this.unreadCount,
    required this.hasNext,
    this.after,
  });

  final List<AppNotification> items;
  final int unreadCount;
  final bool hasNext;
  final int? after;

  factory NotificationPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final pagination = _asMap(json['pagination']) ?? const <String, dynamic>{};
    final after = _asInt(pagination['after']);
    return NotificationPage(
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((item) => AppNotification.fromJson(
                    Map<String, dynamic>.from(item),
                  ))
              .where((item) => item.notificationId > 0)
              .toList(growable: false)
          : const <AppNotification>[],
      unreadCount: _asInt(json['unread_count']),
      hasNext: _asBool(pagination['has_next']),
      after: after > 0 ? after : null,
    );
  }

  @override
  List<Object?> get props => <Object?>[items, unreadCount, hasNext, after];
}

class ReadNotificationResult extends Equatable {
  const ReadNotificationResult({
    required this.notificationId,
    required this.unreadCount,
    required this.isRead,
    this.readAt,
  });

  final int notificationId;
  final int unreadCount;
  final bool isRead;
  final DateTime? readAt;

  factory ReadNotificationResult.fromJson(Map<String, dynamic> json) {
    return ReadNotificationResult(
      notificationId: _asInt(json['notification_id']),
      unreadCount: _asInt(json['unread_count']),
      isRead: _asBool(json['read']),
      readAt: DateTime.tryParse(json['read_at']?.toString() ?? ''),
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[notificationId, unreadCount, isRead, readAt];
}

enum NotificationSoundMode { off, defaultSound, voice }

extension NotificationSoundModeValue on NotificationSoundMode {
  String get storageValue => switch (this) {
        NotificationSoundMode.off => 'OFF',
        NotificationSoundMode.defaultSound => 'DEFAULT',
        NotificationSoundMode.voice => 'VOICE',
      };

  static NotificationSoundMode parse(String? value) {
    return switch (value?.toUpperCase()) {
      'OFF' => NotificationSoundMode.off,
      'VOICE' => NotificationSoundMode.voice,
      _ => NotificationSoundMode.defaultSound,
    };
  }
}

class PushCategorySetting extends Equatable {
  const PushCategorySetting({
    required this.enabled,
    required this.description,
  });

  final bool enabled;
  final String description;

  factory PushCategorySetting.fromJson(Map<String, dynamic> json) {
    return PushCategorySetting(
      enabled: _asBool(json['enabled']),
      description: json['description']?.toString() ?? '',
    );
  }

  PushCategorySetting copyWith({bool? enabled}) {
    return PushCategorySetting(
      enabled: enabled ?? this.enabled,
      description: description,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'enabled': enabled,
        'description': description,
      };

  @override
  List<Object> get props => <Object>[enabled, description];
}

class QuietHours extends Equatable {
  const QuietHours({
    required this.enabled,
    required this.startTime,
    required this.endTime,
  });

  final bool enabled;
  final String startTime;
  final String endTime;

  factory QuietHours.fromJson(Map<String, dynamic> json) {
    return QuietHours(
      enabled: _asBool(json['enabled']),
      startTime: json['start_time']?.toString() ?? '22:00',
      endTime: json['end_time']?.toString() ?? '07:00',
    );
  }

  QuietHours copyWith({bool? enabled, String? startTime, String? endTime}) {
    return QuietHours(
      enabled: enabled ?? this.enabled,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'enabled': enabled,
        'start_time': startTime,
        'end_time': endTime,
      };

  @override
  List<Object> get props => <Object>[enabled, startTime, endTime];
}

class PushSettings extends Equatable {
  const PushSettings({
    required this.pushEnabled,
    required this.categories,
    required this.quietHours,
    required this.soundMode,
    required this.vibrationEnabled,
  });

  static const List<String> categoryKeys = <String>[
    'SOCIAL',
    'ACADEMIC',
    'GAMIFICATION',
    'SYSTEM',
  ];

  final bool pushEnabled;
  final Map<String, PushCategorySetting> categories;
  final QuietHours quietHours;
  final NotificationSoundMode soundMode;
  final bool vibrationEnabled;

  factory PushSettings.fromJson(
    Map<String, dynamic> json, {
    NotificationSoundMode? localSoundMode,
  }) {
    final rawCategories =
        _asMap(json['categories']) ?? const <String, dynamic>{};
    final categories = <String, PushCategorySetting>{};
    for (final key in categoryKeys) {
      final raw = _asMap(rawCategories[key]);
      categories[key] = raw == null
          ? const PushCategorySetting(enabled: true, description: '')
          : PushCategorySetting.fromJson(raw);
    }
    final soundEnabled = _asBool(json['sound_enabled']);
    return PushSettings(
      pushEnabled: _asBool(json['push_enabled']),
      categories: Map<String, PushCategorySetting>.unmodifiable(categories),
      quietHours: QuietHours.fromJson(
        _asMap(json['quiet_hours']) ?? const <String, dynamic>{},
      ),
      soundMode: soundEnabled
          ? (localSoundMode == NotificationSoundMode.voice
              ? NotificationSoundMode.voice
              : NotificationSoundMode.defaultSound)
          : NotificationSoundMode.off,
      vibrationEnabled: _asBool(json['vibration_enabled']),
    );
  }

  PushSettings copyWith({
    bool? pushEnabled,
    Map<String, PushCategorySetting>? categories,
    QuietHours? quietHours,
    NotificationSoundMode? soundMode,
    bool? vibrationEnabled,
  }) {
    return PushSettings(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      categories: Map<String, PushCategorySetting>.unmodifiable(
        categories ?? this.categories,
      ),
      quietHours: quietHours ?? this.quietHours,
      soundMode: soundMode ?? this.soundMode,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
    );
  }

  Map<String, dynamic> toRequestJson() => <String, dynamic>{
        'push_enabled': pushEnabled,
        'categories': categories.map(
          (key, value) => MapEntry<String, dynamic>(key, value.toJson()),
        ),
        'quiet_hours': quietHours.toJson(),
        'sound_enabled': soundMode != NotificationSoundMode.off,
        'vibration_enabled': vibrationEnabled,
      };

  @override
  List<Object> get props => <Object>[
        pushEnabled,
        categories,
        quietHours,
        soundMode,
        vibrationEnabled,
      ];
}
