import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/modules/notification/model/notification_models.dart';

void main() {
  test('parses nullable actor and target while preserving unknown type', () {
    final notification = AppNotification.fromJson(<String, dynamic>{
      'notification_id': 91,
      'type': 'A_FUTURE_NOTIFICATION',
      'title': 'Thông báo mới',
      'body': 'Nội dung',
      'actor': null,
      'target': null,
      'metadata': <String, dynamic>{
        'confirmed_questions': <Map<String, dynamic>>[
          <String, dynamic>{
            'question_id': 8,
            'subject_name': 'IT4788',
            'question_snippet': 'Câu hỏi',
            'points': 2.5,
          },
        ],
      },
      'read_at': null,
      'created_at': '2026-12-03T10:00:00Z',
    });

    expect(notification.notificationId, 91);
    expect(notification.type, 'A_FUTURE_NOTIFICATION');
    expect(notification.hasKnownType, isFalse);
    expect(notification.actor, isNull);
    expect(notification.target, isNull);
    expect(notification.isRead, isFalse);
    expect(notification.metadata?.confirmedQuestions.single.points, 2.5);
  });

  test('parses notification page cursor, actor and target', () {
    final page = NotificationPage.fromJson(<String, dynamic>{
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'notification_id': '42',
          'type': 'NEW_COMMENT',
          'title': 'Bình luận mới',
          'body': 'An đã bình luận',
          'created_at': '2026-12-03T10:00:00Z',
          'read_at': '2026-12-03T10:01:00Z',
          'actor': <String, dynamic>{
            'user_id': 7,
            'full_name': 'Nguyễn Văn An',
          },
          'target': <String, dynamic>{
            'type': 'POST',
            'target_id': 33,
            'url': '/posts/33',
          },
        },
      ],
      'pagination': <String, dynamic>{
        'after': 42,
        'has_next': true,
      },
      'unread_count': 3,
    });

    expect(page.after, 42);
    expect(page.hasNext, isTrue);
    expect(page.unreadCount, 3);
    expect(page.items.single.actor?.userId, 7);
    expect(page.items.single.target?.targetId, 33);
    expect(page.items.single.isRead, isTrue);
  });
}
