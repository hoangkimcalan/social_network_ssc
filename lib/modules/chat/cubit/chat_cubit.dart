import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/chat_models.dart';
import '../repository/chat_repository.dart';
import 'chat_state.dart';

class ChatCubit extends Cubit<ChatState> {
  ChatCubit(
    this._repository, {
    required this.currentUserId,
  }) : super(ChatState(
          connectionStatus: _repository.isRealtimeConnected
              ? ChatConnectionStatus.connected
              : ChatConnectionStatus.disconnected,
        )) {
    _eventSubscription = _repository.realtimeEvents.listen(_onRealtimeEvent);
    _statusSubscription =
        _repository.connectionStatuses.listen(_onConnectionStatus);
  }

  final ChatRepository _repository;
  final int currentUserId;
  late final StreamSubscription<ChatRealtimeEvent> _eventSubscription;
  late final StreamSubscription<ChatConnectionStatus> _statusSubscription;
  Timer? _typingTimer;
  Timer? _peerTypingTimer;
  bool _typingSent = false;

  Future<void> openConversation({
    required int conversationId,
    String? title,
    String? avatarUrl,
  }) async {
    emit(ChatState(
      status: ChatStatus.loading,
      connectionStatus: _repository.isRealtimeConnected
          ? ChatConnectionStatus.connected
          : ChatConnectionStatus.disconnected,
      conversationId: conversationId,
      title: title?.isNotEmpty == true ? title! : 'Tin nhắn',
      avatarUrl: avatarUrl,
    ));
    await _loadFirstPage();
  }

  Future<void> openDirect({
    required int targetUserId,
    required String targetName,
    String? targetAvatarUrl,
  }) async {
    emit(ChatState(
      status: ChatStatus.loading,
      connectionStatus: _repository.isRealtimeConnected
          ? ChatConnectionStatus.connected
          : ChatConnectionStatus.disconnected,
      title: targetName.isNotEmpty ? targetName : 'Tin nhắn',
      avatarUrl: targetAvatarUrl,
    ));
    try {
      final detail = await _repository.createDirectConversation(targetUserId);
      if (detail.type.toUpperCase() != 'DIRECT' || detail.conversationId <= 0) {
        throw const ApiException(
          code: 'INVALID_CONVERSATION',
          message: 'Cuộc trò chuyện không hợp lệ.',
        );
      }
      final other = detail.otherMember(currentUserId);
      emit(state.copyWith(
        conversationId: detail.conversationId,
        title:
            targetName.isNotEmpty ? targetName : other?.fullName ?? detail.name,
        avatarUrl: targetAvatarUrl ?? other?.avatarUrl ?? detail.avatarUrl,
      ));
      await _loadFirstPage();
    } on ApiException catch (error) {
      emit(state.copyWith(status: ChatStatus.failure, message: error.message));
    } on Object {
      emit(state.copyWith(
        status: ChatStatus.failure,
        message: 'Không thể mở cuộc trò chuyện.',
      ));
    }
  }

  Future<void> _loadFirstPage() async {
    final conversationId = state.conversationId;
    if (conversationId == null || conversationId <= 0) return;
    try {
      final page = await _repository.getMessages(conversationId);
      if (page.conversationType.toUpperCase() != 'DIRECT') {
        throw const ApiException(
          code: 'GROUP_CHAT_NOT_SUPPORTED',
          message: 'Ứng dụng hiện chỉ hỗ trợ trò chuyện trực tiếp 1-1.',
        );
      }
      final messages = _sortMessages(page.messages);
      final peerActive = await _loadPresence(conversationId);
      emit(state.copyWith(
        status: ChatStatus.success,
        messages: messages,
        hasNext: page.hasNext,
        nextAfter: page.nextAfter ??
            (messages.isEmpty ? null : messages.last.messageId),
        peerLastReadMessageId: page.lastReadMessageId,
        peerActive: peerActive,
        clearMessage: true,
      ));
      unawaited(_repository.connectRealtime());
      _markNewestRead();
    } on ApiException catch (error) {
      emit(state.copyWith(status: ChatStatus.failure, message: error.message));
    } on Object {
      emit(state.copyWith(
        status: ChatStatus.failure,
        message: 'Không thể tải lịch sử tin nhắn.',
      ));
    }
  }

  Future<bool?> _loadPresence(int conversationId) async {
    try {
      final values = await _repository.getPresence(<int>[conversationId]);
      return values.isEmpty ? null : values.first.active;
    } on Object {
      return null;
    }
  }

  Future<void> loadOlder() async {
    final conversationId = state.conversationId;
    if (conversationId == null ||
        !state.hasNext ||
        state.isLoadingMore ||
        state.nextAfter == null) {
      return;
    }
    emit(state.copyWith(isLoadingMore: true, clearMessage: true));
    try {
      final page = await _repository.getMessages(
        conversationId,
        after: state.nextAfter,
      );
      final merged = <int, ChatMessage>{
        for (final message in state.messages) message.messageId: message,
        for (final message in page.messages) message.messageId: message,
      }.values.toList(growable: false);
      final sorted = _sortMessages(merged);
      emit(state.copyWith(
        messages: sorted,
        hasNext: page.hasNext,
        nextAfter:
            page.nextAfter ?? (sorted.isEmpty ? null : sorted.last.messageId),
        isLoadingMore: false,
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(isLoadingMore: false, message: error.message));
    } on Object {
      emit(state.copyWith(
        isLoadingMore: false,
        message: 'Không thể tải thêm tin nhắn.',
      ));
    }
  }

  Future<bool> sendText(String value) async {
    final content = value.trim();
    final conversationId = state.conversationId;
    if (content.isEmpty || conversationId == null || state.isSending) {
      return false;
    }
    if (state.connectionStatus != ChatConnectionStatus.connected) {
      emit(state.copyWith(
        message: 'Đang kết nối lại. Vui lòng thử gửi sau ít giây.',
      ));
      unawaited(_repository.connectRealtime());
      return false;
    }
    emit(state.copyWith(isSending: true, clearMessage: true));
    try {
      _repository.sendText(SendChatMessageRequest(
        conversationId: conversationId,
        content: content,
      ));
      await _sendTyping(false);
      emit(state.copyWith(isSending: false));
      return true;
    } on Object {
      emit(state.copyWith(
        isSending: false,
        message: 'Không thể gửi tin nhắn. Vui lòng thử lại.',
      ));
      return false;
    }
  }

  Future<void> deleteMessage(
    int messageId,
    DeleteMessageScope scope,
  ) async {
    try {
      await _repository.deleteMessage(messageId, scope);
      final messages = scope == DeleteMessageScope.me
          ? state.messages
              .where((item) => item.messageId != messageId)
              .toList(growable: false)
          : state.messages
              .map((item) => item.messageId == messageId
                  ? item.copyWith(revoked: true)
                  : item)
              .toList(growable: false);
      emit(state.copyWith(
        messages: messages,
        message: scope == DeleteMessageScope.me
            ? 'Đã xóa tin nhắn ở phía bạn.'
            : 'Đã thu hồi tin nhắn.',
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(message: error.message));
    } on Object {
      emit(state.copyWith(message: 'Không thể xóa tin nhắn.'));
    }
  }

  void onComposerChanged(String value) {
    if (value.trim().isEmpty) {
      unawaited(_sendTyping(false));
      return;
    }
    if (!_typingSent) unawaited(_sendTyping(true));
    _typingTimer?.cancel();
    _typingTimer = Timer(
      const Duration(milliseconds: 1200),
      () => unawaited(_sendTyping(false)),
    );
  }

  Future<void> _sendTyping(bool typing) async {
    final conversationId = state.conversationId;
    if (conversationId == null ||
        state.connectionStatus != ChatConnectionStatus.connected) {
      _typingSent = false;
      return;
    }
    try {
      _repository.setTyping(
        conversationId: conversationId,
        typing: typing,
      );
      _typingSent = typing;
    } on Object {
      _typingSent = false;
    }
  }

  void _onRealtimeEvent(ChatRealtimeEvent event) {
    if (event.conversationId != state.conversationId) return;
    switch (event.type) {
      case ChatRealtimeEventType.newMessage:
        final message = event.message;
        if (message == null || message.messageId <= 0) return;
        final merged = <int, ChatMessage>{
          message.messageId: message,
          for (final item in state.messages) item.messageId: item,
        }.values.toList(growable: false);
        emit(state.copyWith(messages: _sortMessages(merged)));
        if (message.senderId != currentUserId) _markNewestRead();
      case ChatRealtimeEventType.messageRevoked:
        final messageId = event.messageId;
        if (messageId == null) return;
        emit(state.copyWith(
          messages: state.messages
              .map((item) => item.messageId == messageId
                  ? item.copyWith(revoked: true)
                  : item)
              .toList(growable: false),
        ));
      case ChatRealtimeEventType.readReceipt:
        if (event.userId != currentUserId && event.messageId != null) {
          emit(state.copyWith(peerLastReadMessageId: event.messageId));
        }
      case ChatRealtimeEventType.typing:
        if (event.userId == currentUserId) return;
        _peerTypingTimer?.cancel();
        emit(state.copyWith(peerTyping: event.typing == true));
        if (event.typing == true) {
          _peerTypingTimer = Timer(const Duration(seconds: 3), () {
            if (!isClosed) emit(state.copyWith(peerTyping: false));
          });
        }
      case ChatRealtimeEventType.unknown:
        break;
    }
  }

  void _onConnectionStatus(ChatConnectionStatus status) {
    if (isClosed) return;
    emit(state.copyWith(connectionStatus: status));
    if (status == ChatConnectionStatus.connected) _markNewestRead();
  }

  void _markNewestRead() {
    if (state.connectionStatus != ChatConnectionStatus.connected ||
        state.messages.isEmpty ||
        state.conversationId == null) {
      return;
    }
    try {
      _repository.markRead(
        conversationId: state.conversationId!,
        messageId: state.messages.first.messageId,
      );
    } on Object {
      // The REST history endpoint already updates read state for latest page.
    }
  }

  List<ChatMessage> _sortMessages(Iterable<ChatMessage> messages) {
    final values = messages.toList(growable: false);
    values.sort((left, right) => right.messageId.compareTo(left.messageId));
    return values;
  }

  void consumeMessage() => emit(state.copyWith(clearMessage: true));

  @override
  Future<void> close() async {
    _typingTimer?.cancel();
    _peerTypingTimer?.cancel();
    if (_typingSent) await _sendTyping(false);
    await _eventSubscription.cancel();
    await _statusSubscription.cancel();
    return super.close();
  }
}
