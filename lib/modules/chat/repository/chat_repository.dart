import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../../../core/utilities/token_storage.dart';
import '../model/chat_models.dart';
import 'chat_realtime_service.dart';

class ChatRepository {
  ChatRepository(ApiClient apiClient, TokenStorage tokenStorage)
      : _apiClient = apiClient,
        _realtime = ChatRealtimeService(tokenStorage);

  final ApiClient _apiClient;
  final ChatRealtimeService _realtime;

  Stream<ChatRealtimeEvent> get realtimeEvents => _realtime.events;
  Stream<ChatConnectionStatus> get connectionStatuses => _realtime.statuses;
  bool get isRealtimeConnected => _realtime.isConnected;

  Future<ConversationPage> getConversations({
    String? cursor,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.conversations,
      queryParameters: <String, dynamic>{
        'limit': limit,
        if (cursor?.isNotEmpty == true) 'cursor': cursor,
      },
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return ConversationPage.fromJson(data);
  }

  Future<ConversationDetail> createDirectConversation(int targetUserId) async {
    final response = await _apiClient.post(
      ApiPaths.directConversation,
      data: <String, dynamic>{'target_user_id': targetUserId},
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return ConversationDetail.fromJson(data);
  }

  Future<MessagePage> getMessages(
    int conversationId, {
    int? after,
    int limit = 30,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.conversationMessages(conversationId),
      queryParameters: <String, dynamic>{
        'limit': limit,
        if (after != null && after > 0) 'after': after,
      },
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return MessagePage.fromJson(data);
  }

  Future<List<ChatPresence>> getPresence(List<int> conversationIds) async {
    if (conversationIds.isEmpty) return const <ChatPresence>[];
    final response = await _apiClient.get(
      ApiPaths.conversationPresence,
      queryParameters: <String, dynamic>{
        'conversation_ids': conversationIds.join(','),
      },
    );
    final data = ApiEnvelope.fromJson(response).requireDataList();
    return data
        .whereType<Map>()
        .map((item) => ChatPresence.fromJson(
              Map<String, dynamic>.from(item),
            ))
        .toList(growable: false);
  }

  Future<void> deleteMessage(
    int messageId,
    DeleteMessageScope scope,
  ) async {
    final response = await _apiClient.delete(
      ApiPaths.messageById(messageId),
      data: <String, dynamic>{'scope': scope.apiValue},
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> connectRealtime() => _realtime.connect();

  void sendText(SendChatMessageRequest request) => _realtime.sendText(request);

  void markRead({required int conversationId, required int messageId}) =>
      _realtime.markRead(
        conversationId: conversationId,
        messageId: messageId,
      );

  void setTyping({required int conversationId, required bool typing}) =>
      _realtime.setTyping(conversationId: conversationId, typing: typing);

  Future<void> close() => _realtime.close();
}
