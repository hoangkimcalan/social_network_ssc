import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../../../core/constants/api_response_codes.dart';
import '../../../core/constants/error_response.dart';
import '../../../core/utilities/token_storage.dart';
import '../model/chat_models.dart';
import 'chat_realtime_service.dart';

class ChatRepository {
  static const Duration _directConversationRetryDelay =
      Duration(milliseconds: 700);

  ChatRepository(ApiClient apiClient, TokenStorage tokenStorage)
      : _apiClient = apiClient,
        _realtime = ChatRealtimeService(tokenStorage) {
    _senderSubscription = _realtime.events.listen(_rememberRealtimeSender);
  }

  final ApiClient _apiClient;
  final ChatRealtimeService _realtime;
  final Map<int, _KnownMessageSender> _knownLatestSenders =
      <int, _KnownMessageSender>{};
  late final StreamSubscription<ChatRealtimeEvent> _senderSubscription;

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
    final page = ConversationPage.fromJson(data);
    return ConversationPage(
      items: page.items.map(_enrichLastMessageSender).toList(growable: false),
      hasNext: page.hasNext,
      nextCursor: page.nextCursor,
    );
  }

  Future<ChatUserSearchPage> searchUsers({
    required String query,
    int? after,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.globalSearch,
      queryParameters: <String, dynamic>{
        'query': query,
        'type': 'USER',
        'limit': limit,
        if (after != null && after > 0) 'after': after,
      },
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return ChatUserSearchPage.fromJson(data);
  }

  Future<ConversationDetail> createDirectConversation(int targetUserId) async {
    // Resolve an existing DIRECT conversation before calling create. Some
    // legacy lecturer pairs currently have duplicate DIRECT rows on the
    // backend, which makes the idempotent create endpoint return HTTP 500 even
    // though their existing conversations remain usable.
    final existing = await _findDirectConversation(targetUserId);
    if (existing != null) return existing;

    try {
      return await _createDirectConversation(targetUserId);
    } on ApiException catch (firstError) {
      if (!_isRetryableDirectError(firstError)) rethrow;

      // The backend can commit the DIRECT conversation and still return 9999
      // while initializing it. Give that transaction time to become visible
      // before invoking the idempotent endpoint again.
      await Future<void>.delayed(_directConversationRetryDelay);
      final committed = await _findDirectConversation(targetUserId);
      if (committed != null) return committed;

      try {
        return await _createDirectConversation(targetUserId);
      } on ApiException catch (secondError) {
        if (!_isRetryableDirectError(secondError)) rethrow;

        // If both create responses fail after the server has already committed
        // the conversation, recover it from the user's conversation list.
        await Future<void>.delayed(_directConversationRetryDelay);
        final recovered = await _findDirectConversation(targetUserId);
        if (recovered != null) return recovered;
        rethrow;
      }
    }
  }

  bool _isRetryableDirectError(ApiException error) =>
      error.code == ApiResponseCodes.unknownSystemError ||
      error.code == ApiResponseCodes.unhandledException ||
      (error.httpStatus != null && error.httpStatus! >= 500);

  Future<ConversationDetail> _createDirectConversation(int targetUserId) async {
    final response = await _apiClient.post(
      ApiPaths.directConversation,
      data: <String, dynamic>{'target_user_id': targetUserId},
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return ConversationDetail.fromJson(data);
  }

  Future<ConversationDetail?> _findDirectConversation(int targetUserId) async {
    try {
      final page = await getConversations(limit: 100);
      for (final conversation in page.items) {
        if (!conversation.isDirect || conversation.conversationId <= 0) {
          continue;
        }
        try {
          final response = await _apiClient.get(
            ApiPaths.conversationMembers(conversation.conversationId),
          );
          final rawMembers = ApiEnvelope.fromJson(response).requireDataList();
          final members = rawMembers
              .whereType<Map>()
              .map((item) => ConversationMember.fromJson(
                    Map<String, dynamic>.from(item),
                  ))
              .where((member) => member.userId > 0)
              .toList(growable: false);
          if (!members.any((member) => member.userId == targetUserId)) {
            continue;
          }
          return ConversationDetail(
            conversationId: conversation.conversationId,
            type: conversation.type,
            name: conversation.displayName,
            avatarUrl: conversation.displayAvatarUrl,
            members: members,
          );
        } on ApiException {
          // One inaccessible/stale conversation must not abort recovery of the
          // conversation that was just created.
          continue;
        }
      }
    } on ApiException {
      return null;
    }
    return null;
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
    final page = MessagePage.fromJson(data);
    if (page.messages.isNotEmpty) {
      final latest = page.messages.reduce(
        (left, right) => left.messageId > right.messageId ? left : right,
      );
      _rememberSender(
        conversationId: conversationId,
        messageId: latest.messageId,
        senderId: latest.senderId,
      );
    }
    return page;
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

  Future<void> disconnectRealtime() {
    _knownLatestSenders.clear();
    return _realtime.disconnect();
  }

  Future<String> uploadChatImage({
    required List<int> bytes,
    required String fileName,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.mediaUpload,
      queryParameters: const <String, dynamic>{'purpose': 'CHAT'},
      contentType: Headers.multipartFormDataContentType,
      data: FormData.fromMap(<String, dynamic>{
        'file': MultipartFile.fromBytes(bytes, filename: fileName),
      }),
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    final url = data['url']?.toString().trim() ?? '';
    if (url.isEmpty) {
      throw const FormatException('Máy chủ không trả về URL ảnh.');
    }
    return url;
  }

  void sendMessage(SendChatMessageRequest request) =>
      _realtime.sendMessage(request);

  void markRead({required int conversationId, required int messageId}) =>
      _realtime.markRead(
        conversationId: conversationId,
        messageId: messageId,
      );

  void setTyping({required int conversationId, required bool typing}) =>
      _realtime.setTyping(conversationId: conversationId, typing: typing);

  void _rememberRealtimeSender(ChatRealtimeEvent event) {
    final message = event.message;
    if (event.type != ChatRealtimeEventType.newMessage || message == null) {
      return;
    }
    _rememberSender(
      conversationId: event.conversationId,
      messageId: message.messageId,
      senderId: message.senderId > 0 ? message.senderId : event.userId ?? 0,
    );
  }

  void _rememberSender({
    required int conversationId,
    required int messageId,
    required int senderId,
  }) {
    if (conversationId <= 0 || messageId <= 0 || senderId <= 0) return;
    final current = _knownLatestSenders[conversationId];
    if (current != null && current.messageId > messageId) return;
    _knownLatestSenders[conversationId] = _KnownMessageSender(
      messageId: messageId,
      senderId: senderId,
    );
  }

  ChatConversation _enrichLastMessageSender(ChatConversation conversation) {
    final lastMessage = conversation.lastMessage;
    if (lastMessage == null) return conversation;
    if (lastMessage.senderId > 0) {
      _rememberSender(
        conversationId: conversation.conversationId,
        messageId: lastMessage.messageId,
        senderId: lastMessage.senderId,
      );
      return conversation;
    }
    final known = _knownLatestSenders[conversation.conversationId];
    if (known == null || known.messageId != lastMessage.messageId) {
      return conversation;
    }
    return conversation.copyWith(
      lastMessage: lastMessage.copyWith(senderId: known.senderId),
    );
  }

  Future<void> close() async {
    await _senderSubscription.cancel();
    await _realtime.close();
  }
}

class _KnownMessageSender {
  const _KnownMessageSender({
    required this.messageId,
    required this.senderId,
  });

  final int messageId;
  final int senderId;
}
