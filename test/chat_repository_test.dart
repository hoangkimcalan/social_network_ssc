import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/core/constants/api_client.dart';
import 'package:socialnetwork/core/constants/api_paths.dart';
import 'package:socialnetwork/core/utilities/token_storage.dart';
import 'package:socialnetwork/modules/chat/repository/chat_repository.dart';

void main() {
  test(
    'opens an existing lecturer direct conversation without creating another',
    () async {
      final tokenStorage = TokenStorage(const FlutterSecureStorage());
      final apiClient = _ExistingDirectApiClient(tokenStorage);
      final repository = ChatRepository(apiClient, tokenStorage);
      addTearDown(repository.close);
      addTearDown(apiClient.close);

      final conversation = await repository.createDirectConversation(254);

      expect(conversation.conversationId, 806);
      expect(conversation.type, 'DIRECT');
      expect(conversation.memberById(252), isNotNull);
      expect(conversation.memberById(254), isNotNull);
      expect(apiClient.directCreateCalls, 0);
    },
  );
}

class _ExistingDirectApiClient extends ApiClient {
  _ExistingDirectApiClient(TokenStorage tokenStorage)
      : super(tokenStorage: tokenStorage);

  int directCreateCalls = 0;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) async {
    if (path == ApiPaths.conversations) {
      return <String, dynamic>{
        'code': '1000',
        'message': 'SUCCESS',
        'data': <String, dynamic>{
          'items': <Map<String, dynamic>>[
            <String, dynamic>{
              'conversation_id': 806,
              'type': 'DIRECT',
              'display_name': 'Giảng viên kiểm thử',
              'display_avatar_url': null,
              'member_count': 2,
              'unread_count': 0,
              'muted': false,
              'updated_at': '2026-12-03T09:00:37Z',
            },
          ],
          'pagination': <String, dynamic>{'has_next': false},
          'next_cursor': null,
        },
      };
    }
    if (path == ApiPaths.conversationMembers(806)) {
      return <String, dynamic>{
        'code': '1000',
        'message': 'SUCCESS',
        'data': <Map<String, dynamic>>[
          <String, dynamic>{
            'user_id': 252,
            'full_name': 'Giảng viên hiện tại',
          },
          <String, dynamic>{
            'user_id': 254,
            'full_name': 'Giảng viên kiểm thử',
          },
        ],
      };
    }
    throw StateError('Unexpected GET $path');
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    String? contentType,
    bool requiresAuth = true,
  }) async {
    if (path == ApiPaths.directConversation) directCreateCalls++;
    throw StateError('Unexpected POST $path');
  }
}
