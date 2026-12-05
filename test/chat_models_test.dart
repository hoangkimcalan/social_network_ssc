import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/core/constants/api_paths.dart';
import 'package:socialnetwork/core/constants/app_routes.dart';
import 'package:socialnetwork/modules/chat/model/chat_models.dart';

void main() {
  test('conversation page parses cursor, unread count and latest message', () {
    final page = ConversationPage.fromJson(<String, dynamic>{
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'conversation_id': 42,
          'type': 'DIRECT',
          'display_name': 'Nguyễn Văn A',
          'display_avatar_url': 'https://media.example.com/avatar.png',
          'unread_count': 3,
          'member_count': 2,
          'muted': false,
          'last_message': <String, dynamic>{
            'message_id': 501,
            'sender_id': 67,
            'content': 'Chào bạn',
            'message_type': 'TEXT',
            'revoked': false,
            'created_at': '2026-12-03T07:00:00Z',
          },
        },
      ],
      'pagination': <String, dynamic>{'has_next': true},
      'next_cursor': '2026-12-03T07:00:00Z|42',
    });

    expect(page.items, hasLength(1));
    expect(page.items.single.isDirect, isTrue);
    expect(page.items.single.unreadCount, 3);
    expect(page.items.single.lastMessage?.preview, 'Chào bạn');
    expect(page.items.single.lastMessage?.previewFor(67), 'Bạn: Chào bạn');
    expect(page.items.single.lastMessage?.previewFor(68), 'Chào bạn');
    expect(page.hasNext, isTrue);
    expect(page.nextCursor, '2026-12-03T07:00:00Z|42');
  });

  test('message page parses history and read receipt cursor', () {
    final page = MessagePage.fromJson(<String, dynamic>{
      'conversation_id': 42,
      'conversation_type': 'DIRECT',
      'last_read_message_id': 500,
      'messages': <Map<String, dynamic>>[
        <String, dynamic>{
          'message_id': 501,
          'sender_id': 67,
          'sender_name': 'Hoàng Kim Cả',
          'content': 'Tin nhắn thử nghiệm',
          'message_type': 'TEXT',
          'media_urls': <String>[],
          'revoked': false,
          'edited': false,
          'created_at': '2026-12-03T07:00:00Z',
        },
      ],
      'pagination': <String, dynamic>{
        'after': 480,
        'has_next': true,
      },
    });

    expect(page.conversationId, 42);
    expect(page.conversationType, 'DIRECT');
    expect(page.messages.single.messageId, 501);
    expect(page.lastReadMessageId, 500);
    expect(page.nextAfter, 480);
    expect(page.hasNext, isTrue);
  });

  test('latest conversation message is built from the exact realtime message',
      () {
    final message = ChatMessage.fromJson(<String, dynamic>{
      'message_id': 502,
      'sender_id': 67,
      'content': 'Tin mới nhất',
      'message_type': 'TEXT',
      'created_at': '2026-12-03T08:00:00Z',
    });

    final latest = ChatLastMessage.fromMessage(message);

    expect(latest.messageId, 502);
    expect(latest.senderId, 67);
    expect(latest.preview, 'Tin mới nhất');
    expect(latest.previewFor(67), 'Bạn: Tin mới nhất');
    expect(latest.createdAt, DateTime.parse('2026-12-03T08:00:00Z'));
  });

  test('realtime event accepts wrapped NEW_MESSAGE payload', () {
    final event = ChatRealtimeEvent.fromJson(<String, dynamic>{
      'event_type': 'NEW_MESSAGE',
      'data': <String, dynamic>{
        'conversation_id': 42,
        'message': <String, dynamic>{
          'message_id': 502,
          'sender_id': 68,
          'sender_name': 'Sinh viên B',
          'content': 'Tin nhắn realtime',
          'message_type': 'TEXT',
          'media_urls': <String>[],
          'revoked': false,
          'edited': false,
        },
      },
    });

    expect(event.type, ChatRealtimeEventType.newMessage);
    expect(event.conversationId, 42);
    expect(event.message?.messageId, 502);
    expect(event.message?.content, 'Tin nhắn realtime');
  });

  test('realtime message reads sender from nested sender object', () {
    final event = ChatRealtimeEvent.fromJson(<String, dynamic>{
      'event_type': 'NEW_MESSAGE',
      'data': <String, dynamic>{
        'conversation_id': 42,
        'message': <String, dynamic>{
          'message_id': 503,
          'sender': <String, dynamic>{
            'id': 67,
            'full_name': 'Current user',
            'avatar_url': 'https://media.example.com/avatar.png',
          },
          'content': 'Fresh message',
          'message_type': 'TEXT',
        },
      },
    });

    expect(event.userId, 67);
    expect(event.message?.senderId, 67);
    expect(event.message?.senderName, 'Current user');
  });

  test('realtime event exposes sender id stored outside message', () {
    final event = ChatRealtimeEvent.fromJson(<String, dynamic>{
      'event_type': 'NEW_MESSAGE',
      'data': <String, dynamic>{
        'conversation_id': 42,
        'sender_id': 67,
        'message': <String, dynamic>{
          'message_id': 504,
          'content': 'Fresh message',
          'message_type': 'TEXT',
        },
      },
    });

    expect(event.userId, 67);
    expect(event.message?.senderId, 0);
  });

  test('realtime NEW_MESSAGE trusts message identity over envelope identity',
      () {
    final event = ChatRealtimeEvent.fromJson(<String, dynamic>{
      'event_type': 'NEW_MESSAGE',
      'conversation_id': 999,
      'data': <String, dynamic>{
        'conversation_id': 998,
        'user_id': 88,
        'message': <String, dynamic>{
          'message_id': 505,
          'conversation_id': 42,
          'sender_id': 67,
          'content': 'Tin nhắn đúng cuộc hội thoại',
          'message_type': 'TEXT',
        },
      },
    });

    expect(event.conversationId, 42);
    expect(event.userId, 67);
    expect(event.message?.senderId, 67);
  });

  test('conversation detail finds the exact direct-chat member', () {
    final detail = ConversationDetail.fromJson(<String, dynamic>{
      'conversation_id': 42,
      'type': 'DIRECT',
      'members': <Map<String, dynamic>>[
        <String, dynamic>{'user_id': 67, 'full_name': 'Người hiện tại'},
        <String, dynamic>{'user_id': 88, 'full_name': 'Người nhận'},
      ],
    });

    expect(detail.memberById(88)?.fullName, 'Người nhận');
    expect(detail.memberById(999), isNull);
  });

  test('user search page parses USER results and cursor pagination', () {
    final page = ChatUserSearchPage.fromJson(<String, dynamic>{
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'type': 'USER',
          'relevance_score': 4.2,
          'user': <String, dynamic>{
            'user_id': 68,
            'full_name': 'Sinh viên B',
            'student_lecturer_code': '20200068',
            'email': 'student68@sis.hust.edu.vn',
            'avatar_url': 'https://media.example.com/avatar.png',
            'role': 'STUDENT',
          },
        },
        <String, dynamic>{
          'type': 'POST',
          'post': <String, dynamic>{'post_id': 10},
        },
      ],
      'pagination': <String, dynamic>{
        'after': 68,
        'has_next': true,
      },
    });

    expect(page.items, hasLength(1));
    expect(page.items.single.userId, 68);
    expect(page.items.single.roleLabel, 'Sinh viên');
    expect(page.nextAfter, 68);
    expect(page.hasNext, isTrue);
  });

  test('STOMP text request follows current snake_case contract', () {
    const request = SendChatMessageRequest(
      conversationId: 42,
      content: 'Cùng trao đổi bài học nhé',
    );

    expect(request.toJson(), <String, dynamic>{
      'conversation_id': 42,
      'content': 'Cùng trao đổi bài học nhé',
      'message_type': 'TEXT',
      'media_urls': <String>[],
      'reply_to_message_id': null,
    });
    expect(DeleteMessageScope.me.apiValue, 'ME');
    expect(DeleteMessageScope.everyone.apiValue, 'EVERYONE');
  });

  test('STOMP image request sends uploaded CHAT media URL', () {
    const request = SendChatMessageRequest(
      conversationId: 42,
      content: '',
      messageType: 'IMAGE',
      mediaUrls: <String>['https://media.example.com/chat/photo.jpg'],
    );

    expect(request.toJson(), <String, dynamic>{
      'conversation_id': 42,
      'content': '',
      'message_type': 'IMAGE',
      'media_urls': <String>[
        'https://media.example.com/chat/photo.jpg',
      ],
      'reply_to_message_id': null,
    });
  });

  test('chat endpoints and routes keep positive server IDs', () {
    expect(
      ApiPaths.conversationMessages(42),
      '/conversations/42/messages',
    );
    expect(ApiPaths.messageById(501), '/messages/501');
    expect(AppRoutes.conversation(42), '/conversations/42');
    expect(AppRoutes.directChat(68), '/conversations/direct/68');
    expect(ApiPaths.globalSearch, '/search');
  });
}
