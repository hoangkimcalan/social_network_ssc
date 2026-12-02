import 'package:equatable/equatable.dart';

import '../model/chat_models.dart';

enum ChatStatus { initial, loading, success, failure }

class ChatState extends Equatable {
  const ChatState({
    this.status = ChatStatus.initial,
    this.connectionStatus = ChatConnectionStatus.disconnected,
    this.messages = const <ChatMessage>[],
    this.title = 'Tin nhắn',
    this.hasNext = false,
    this.isLoadingMore = false,
    this.isSending = false,
    this.peerTyping = false,
    this.peerActive,
    this.conversationId,
    this.avatarUrl,
    this.nextAfter,
    this.peerLastReadMessageId,
    this.message,
  });

  final ChatStatus status;
  final ChatConnectionStatus connectionStatus;
  final int? conversationId;
  final String title;
  final String? avatarUrl;
  final List<ChatMessage> messages;
  final bool hasNext;
  final int? nextAfter;
  final bool isLoadingMore;
  final bool isSending;
  final bool peerTyping;
  final bool? peerActive;
  final int? peerLastReadMessageId;
  final String? message;

  ChatState copyWith({
    ChatStatus? status,
    ChatConnectionStatus? connectionStatus,
    int? conversationId,
    String? title,
    String? avatarUrl,
    List<ChatMessage>? messages,
    bool? hasNext,
    int? nextAfter,
    bool? isLoadingMore,
    bool? isSending,
    bool? peerTyping,
    bool? peerActive,
    int? peerLastReadMessageId,
    String? message,
    bool clearAvatar = false,
    bool clearNextAfter = false,
    bool clearMessage = false,
    bool clearPeerActive = false,
  }) {
    return ChatState(
      status: status ?? this.status,
      connectionStatus: connectionStatus ?? this.connectionStatus,
      conversationId: conversationId ?? this.conversationId,
      title: title ?? this.title,
      avatarUrl: clearAvatar ? null : avatarUrl ?? this.avatarUrl,
      messages: messages ?? this.messages,
      hasNext: hasNext ?? this.hasNext,
      nextAfter: clearNextAfter ? null : nextAfter ?? this.nextAfter,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isSending: isSending ?? this.isSending,
      peerTyping: peerTyping ?? this.peerTyping,
      peerActive: clearPeerActive ? null : peerActive ?? this.peerActive,
      peerLastReadMessageId:
          peerLastReadMessageId ?? this.peerLastReadMessageId,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        connectionStatus,
        conversationId,
        title,
        avatarUrl,
        messages,
        hasNext,
        nextAfter,
        isLoadingMore,
        isSending,
        peerTyping,
        peerActive,
        peerLastReadMessageId,
        message,
      ];
}
