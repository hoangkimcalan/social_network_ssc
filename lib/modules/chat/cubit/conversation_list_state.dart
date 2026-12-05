import 'package:equatable/equatable.dart';

import '../model/chat_models.dart';

enum ConversationListStatus { initial, loading, success, failure }

enum ChatUserSearchStatus { initial, loading, success, failure }

class ConversationListState extends Equatable {
  const ConversationListState({
    this.status = ConversationListStatus.initial,
    this.conversations = const <ChatConversation>[],
    this.presence = const <int, bool>{},
    this.connectionStatus = ChatConnectionStatus.disconnected,
    this.hasNext = false,
    this.isLoadingMore = false,
    this.searchQuery = '',
    this.searchStatus = ChatUserSearchStatus.initial,
    this.searchResults = const <ChatUserSearchResult>[],
    this.searchHasNext = false,
    this.isLoadingMoreSearch = false,
    this.nextCursor,
    this.searchAfter,
    this.message,
    this.searchMessage,
  });

  final ConversationListStatus status;
  final List<ChatConversation> conversations;
  final Map<int, bool> presence;
  final ChatConnectionStatus connectionStatus;
  final bool hasNext;
  final bool isLoadingMore;
  final String searchQuery;
  final ChatUserSearchStatus searchStatus;
  final List<ChatUserSearchResult> searchResults;
  final bool searchHasNext;
  final bool isLoadingMoreSearch;
  final String? nextCursor;
  final int? searchAfter;
  final String? message;
  final String? searchMessage;

  bool get isSearching => searchQuery.isNotEmpty;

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
    String? searchQuery,
    ChatUserSearchStatus? searchStatus,
    List<ChatUserSearchResult>? searchResults,
    bool? searchHasNext,
    bool? isLoadingMoreSearch,
    String? nextCursor,
    int? searchAfter,
    String? message,
    String? searchMessage,
    bool clearCursor = false,
    bool clearSearchAfter = false,
    bool clearMessage = false,
    bool clearSearchMessage = false,
  }) {
    return ConversationListState(
      status: status ?? this.status,
      conversations: conversations ?? this.conversations,
      presence: presence ?? this.presence,
      connectionStatus: connectionStatus ?? this.connectionStatus,
      hasNext: hasNext ?? this.hasNext,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      searchQuery: searchQuery ?? this.searchQuery,
      searchStatus: searchStatus ?? this.searchStatus,
      searchResults: searchResults ?? this.searchResults,
      searchHasNext: searchHasNext ?? this.searchHasNext,
      isLoadingMoreSearch: isLoadingMoreSearch ?? this.isLoadingMoreSearch,
      nextCursor: clearCursor ? null : nextCursor ?? this.nextCursor,
      searchAfter: clearSearchAfter ? null : searchAfter ?? this.searchAfter,
      message: clearMessage ? null : message ?? this.message,
      searchMessage:
          clearSearchMessage ? null : searchMessage ?? this.searchMessage,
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
        searchQuery,
        searchStatus,
        searchResults,
        searchHasNext,
        isLoadingMoreSearch,
        nextCursor,
        searchAfter,
        message,
        searchMessage,
      ];
}
