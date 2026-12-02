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

  test('chat endpoints and routes keep positive server IDs', () {
    expect(
      ApiPaths.conversationMessages(42),
      '/conversations/42/messages',
    );
    expect(ApiPaths.messageById(501), '/messages/501');
    expect(AppRoutes.conversation(42), '/conversations/42');
    expect(AppRoutes.directChat(68), '/conversations/direct/68');
  });
}
