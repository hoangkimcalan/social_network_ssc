import 'dart:convert';

import '../../../core/constants/app_routes.dart';
import '../model/notification_models.dart';

abstract final class NotificationNavigation {
  static String? fromTarget(
    NotificationTarget? target, {
    required bool isLecturer,
  }) {
    if (target == null || target.targetId <= 0) return null;
    final url = target.url;
    if (url != null && isSafeInternalRoute(url)) return url;
    return _fromParts(
      type: target.type,
      targetId: target.targetId,
      isLecturer: isLecturer,
    );
  }

  static String? fromRemoteData(
    Map<String, dynamic> data, {
    required bool isLecturer,
  }) {
    final nestedTarget = _targetMap(data['target']);
    final route = _firstString(<Object?>[
      nestedTarget?['url'],
      data['target_url'],
      data['route'],
      data['url'],
    ]);
    if (route != null && isSafeInternalRoute(route)) return route;

    final type = _firstString(<Object?>[
      nestedTarget?['type'],
      data['target_type'],
      data['entity_type'],
    ]);
    final targetId = _firstPositiveInt(<Object?>[
      nestedTarget?['target_id'],
      data['target_id'],
      data['post_id'],
      data['conversation_id'],
      data['session_id'],
      data['user_id'],
      data['badge_id'],
    ]);
    if (type != null && targetId != null) {
      return _fromParts(
        type: type,
        targetId: targetId,
        isLecturer: isLecturer,
      );
    }

    for (final entry in <(String, Object?)>[
      ('POST', data['post_id']),
      ('CONVERSATION', data['conversation_id']),
      ('SESSION', data['session_id']),
      ('USER', data['user_id']),
      ('BADGE', data['badge_id']),
    ]) {
      final id = _positiveInt(entry.$2);
      if (id != null) {
        return _fromParts(
          type: entry.$1,
          targetId: id,
          isLecturer: isLecturer,
        );
      }
    }
    return null;
  }

  static bool isSafeInternalRoute(String route) {
    return route == AppRoutes.badges ||
        RegExp(r'^/posts/\d+$').hasMatch(route) ||
        RegExp(r'^/profile/\d+$').hasMatch(route) ||
        RegExp(r'^/submissions/\d+$').hasMatch(route) ||
        RegExp(r'^/question-reviews/\d+$').hasMatch(route) ||
        RegExp(r'^/conversations/\d+$').hasMatch(route) ||
        RegExp(r'^/practice/\d+$').hasMatch(route);
  }

  static String? _fromParts({
    required String type,
    required int targetId,
    required bool isLecturer,
  }) {
    return switch (type.trim().toUpperCase()) {
      'BADGE' => AppRoutes.badges,
      'POST' => AppRoutes.postDetail(targetId),
      'USER' => AppRoutes.publicProfile(targetId),
      'CONVERSATION' => AppRoutes.conversation(targetId),
      'SESSION' => isLecturer
          ? AppRoutes.questionReviewDetail(targetId)
          : AppRoutes.submissionDetail(targetId),
      _ => null,
    };
  }

  static Map<String, dynamic>? _targetMap(Object? value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    if (value is! String || value.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(value);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } on FormatException {
      return null;
    }
  }

  static String? _firstString(Iterable<Object?> values) {
    for (final value in values) {
      final text = value?.toString().trim();
      if (text?.isNotEmpty == true) return text;
    }
    return null;
  }

  static int? _firstPositiveInt(Iterable<Object?> values) {
    for (final value in values) {
      final parsed = _positiveInt(value);
      if (parsed != null) return parsed;
    }
    return null;
  }

  static int? _positiveInt(Object? value) {
    final parsed =
        value is num ? value.toInt() : int.tryParse(value?.toString() ?? '');
    return parsed != null && parsed > 0 ? parsed : null;
  }
}
