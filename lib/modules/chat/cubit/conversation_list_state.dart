import 'package:equatable/equatable.dart';

import '../model/chat_models.dart';

enum ConversationListStatus { initial, loading, success, failure }

class ConversationListState extends Equatable {
  const ConversationListState({
    this.status = ConversationListStatus.initial,
    this.conversations = const <ChatConversation>[],
    this.presence = const <int, bool>{},
    this.connectionStatus = ChatConnectionStatus.disconnected,
    this.hasNext = false,
    this.isLoadingMore = false,
    this.nextCursor,
    this.message,
  });

  final ConversationListStatus status;
  final List<ChatConversation> conversations;
  final Map<int, bool> presence;
  final ChatConnectionStatus connectionStatus;
  final bool hasNext;
  final bool isLoadingMore;
  final String? nextCursor;
  final String? message;

  int get totalUnread => conversations.fold<int>(
        0,
        (total, item) => total + item.unreadCount,
      );

  ConversationListState copyWith({
    ConversationListStatus? status,
    List<ChatConversation>? conversations,
    Map<int, bool>? presence,
    ChatConnectionStatus? connectionStatus,
    bool? hasNext,
    bool? isLoadingMore,
    String? nextCursor,
    String? message,
    bool clearCursor = false,
    bool clearMessage = false,
  }) {
    return ConversationListState(
      status: status ?? this.status,
      conversations: conversations ?? this.conversations,
      presence: presence ?? this.presence,
      connectionStatus: connectionStatus ?? this.connectionStatus,
      hasNext: hasNext ?? this.hasNext,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      nextCursor: clearCursor ? null : nextCursor ?? this.nextCursor,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        conversations,
        presence,
        connectionStatus,
        hasNext,
        isLoadingMore,
        nextCursor,
        message,
      ];
}
