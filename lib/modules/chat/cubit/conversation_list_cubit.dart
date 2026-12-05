import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/chat_models.dart';
import '../repository/chat_repository.dart';
import 'conversation_list_state.dart';

class ConversationListCubit extends Cubit<ConversationListState> {
  ConversationListCubit(
    this._repository, {
    required this.currentUserId,
  }) : super(ConversationListState(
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
  Timer? _refreshTimer;
  Timer? _searchTimer;
  int _searchRevision = 0;

  Future<void> load({bool refresh = false}) async {
    if (isClosed) return;
    if (state.status == ConversationListStatus.loading && !refresh) return;
    emit(state.copyWith(
      status: state.conversations.isEmpty
          ? ConversationListStatus.loading
          : ConversationListStatus.success,
      clearMessage: true,
    ));
    try {
      final page = await _repository.getConversations();
      final direct = page.items
          .where((item) => item.isDirect && item.conversationId > 0)
          .toList(growable: false);
      final presence = await _loadPresence(direct);
      if (isClosed) return;
      emit(ConversationListState(
        status: ConversationListStatus.success,
        conversations: direct,
        presence: presence,
        connectionStatus: state.connectionStatus,
        hasNext: page.hasNext,
        nextCursor: page.nextCursor,
      ));
      unawaited(_repository.connectRealtime());
    } on ApiException catch (error) {
      if (isClosed) return;
      emit(state.copyWith(
        status: state.conversations.isEmpty
            ? ConversationListStatus.failure
            : ConversationListStatus.success,
        message: error.message,
      ));
    } on Object {
      if (isClosed) return;
      emit(state.copyWith(
        status: state.conversations.isEmpty
            ? ConversationListStatus.failure
            : ConversationListStatus.success,
        message: 'Không thể tải danh sách cuộc trò chuyện.',
      ));
    }
  }

  Future<void> loadMore() async {
    if (isClosed) return;
    if (!state.hasNext || state.isLoadingMore || state.nextCursor == null) {
      return;
    }
    emit(state.copyWith(isLoadingMore: true, clearMessage: true));
    try {
      final page = await _repository.getConversations(
        cursor: state.nextCursor,
      );
      final merged = <int, ChatConversation>{
        for (final item in state.conversations) item.conversationId: item,
        for (final item in page.items.where((item) => item.isDirect))
          item.conversationId: item,
      }.values.toList(growable: false);
      final presence = <int, bool>{
        ...state.presence,
        ...await _loadPresence(merged),
      };
      if (isClosed) return;
      emit(state.copyWith(
        status: ConversationListStatus.success,
        conversations: merged,
        presence: presence,
        hasNext: page.hasNext,
        nextCursor: page.nextCursor,
        isLoadingMore: false,
      ));
    } on ApiException catch (error) {
      if (isClosed) return;
      emit(state.copyWith(isLoadingMore: false, message: error.message));
    } on Object {
      if (isClosed) return;
      emit(state.copyWith(
        isLoadingMore: false,
        message: 'Không thể tải thêm cuộc trò chuyện.',
      ));
    }
  }

  void markOpened(int conversationId) {
    emit(state.copyWith(
      conversations: state.conversations
          .map((item) => item.conversationId == conversationId
              ? item.copyWith(unreadCount: 0)
              : item)
          .toList(growable: false),
    ));
  }

  void onSearchChanged(String value) {
    final query = value.trim();
    _searchTimer?.cancel();
    final revision = ++_searchRevision;
    if (query.isEmpty) {
      emit(state.copyWith(
        searchQuery: '',
        searchStatus: ChatUserSearchStatus.initial,
        searchResults: const <ChatUserSearchResult>[],
        searchHasNext: false,
        isLoadingMoreSearch: false,
        clearSearchAfter: true,
        clearSearchMessage: true,
      ));
      return;
    }
    emit(state.copyWith(
      searchQuery: query,
      searchStatus: ChatUserSearchStatus.loading,
      searchResults: const <ChatUserSearchResult>[],
      searchHasNext: false,
      isLoadingMoreSearch: false,
      clearSearchAfter: true,
      clearSearchMessage: true,
    ));
    _searchTimer = Timer(
      const Duration(milliseconds: 350),
      () => unawaited(_searchFirstPage(query, revision)),
    );
  }

  Future<void> searchImmediately(String value) async {
    final query = value.trim();
    _searchTimer?.cancel();
    if (query.isEmpty) {
      onSearchChanged('');
      return;
    }
    final revision = ++_searchRevision;
    emit(state.copyWith(
      searchQuery: query,
      searchStatus: ChatUserSearchStatus.loading,
      searchResults: const <ChatUserSearchResult>[],
      searchHasNext: false,
      isLoadingMoreSearch: false,
      clearSearchAfter: true,
      clearSearchMessage: true,
    ));
    await _searchFirstPage(query, revision);
  }

  Future<void> loadMoreSearchResults() async {
    if (!state.isSearching ||
        !state.searchHasNext ||
        state.isLoadingMoreSearch ||
        state.searchAfter == null) {
      return;
    }
    final query = state.searchQuery;
    final revision = _searchRevision;
    emit(state.copyWith(
      isLoadingMoreSearch: true,
      clearSearchMessage: true,
    ));
    try {
      final page = await _repository.searchUsers(
        query: query,
        after: state.searchAfter,
      );
      if (isClosed ||
          revision != _searchRevision ||
          query != state.searchQuery) {
        return;
      }
      final merged = <int, ChatUserSearchResult>{
        for (final user in state.searchResults) user.userId: user,
        for (final user in page.items)
          if (user.userId != currentUserId) user.userId: user,
      }.values.toList(growable: false);
      emit(state.copyWith(
        searchStatus: ChatUserSearchStatus.success,
        searchResults: merged,
        searchHasNext: page.hasNext,
        searchAfter: page.nextAfter,
        clearSearchAfter: page.nextAfter == null,
        isLoadingMoreSearch: false,
      ));
    } on ApiException catch (error) {
      if (isClosed || revision != _searchRevision) return;
      emit(state.copyWith(
        isLoadingMoreSearch: false,
        searchMessage: error.message,
      ));
    } on Object {
      if (isClosed || revision != _searchRevision) return;
      emit(state.copyWith(
        isLoadingMoreSearch: false,
        searchMessage: 'Không thể tải thêm kết quả tìm kiếm.',
      ));
    }
  }

  Future<void> _searchFirstPage(String query, int revision) async {
    try {
      final page = await _repository.searchUsers(query: query);
      if (isClosed ||
          revision != _searchRevision ||
          query != state.searchQuery) {
        return;
      }
      emit(state.copyWith(
        searchStatus: ChatUserSearchStatus.success,
        searchResults: page.items
            .where((user) => user.userId != currentUserId)
            .toList(growable: false),
        searchHasNext: page.hasNext,
        searchAfter: page.nextAfter,
        clearSearchAfter: page.nextAfter == null,
        isLoadingMoreSearch: false,
        clearSearchMessage: true,
      ));
    } on ApiException catch (error) {
      if (isClosed || revision != _searchRevision) return;
      emit(state.copyWith(
        searchStatus: ChatUserSearchStatus.failure,
        searchResults: const <ChatUserSearchResult>[],
        searchHasNext: false,
        isLoadingMoreSearch: false,
        clearSearchAfter: true,
        searchMessage: error.message,
      ));
    } on Object {
      if (isClosed || revision != _searchRevision) return;
      emit(state.copyWith(
        searchStatus: ChatUserSearchStatus.failure,
        searchResults: const <ChatUserSearchResult>[],
        searchHasNext: false,
        isLoadingMoreSearch: false,
        clearSearchAfter: true,
        searchMessage: 'Không thể tìm kiếm người dùng.',
      ));
    }
  }

  Future<Map<int, bool>> _loadPresence(
    List<ChatConversation> conversations,
  ) async {
    try {
      final values = await _repository.getPresence(
        conversations.map((item) => item.conversationId).toList(),
      );
      return <int, bool>{
        for (final item in values) item.conversationId: item.active,
      };
    } on Object {
      return const <int, bool>{};
    }
  }

  void _onRealtimeEvent(ChatRealtimeEvent event) {
    if (event.type == ChatRealtimeEventType.unknown) return;
    if (event.type == ChatRealtimeEventType.newMessage &&
        _applyNewMessage(event)) {
      return;
    }
    _refreshTimer?.cancel();
    _refreshTimer = Timer(const Duration(milliseconds: 350), () {
      if (!isClosed) unawaited(load(refresh: true));
    });
  }

  bool _applyNewMessage(ChatRealtimeEvent event) {
    final message = event.message;
    if (event.conversationId <= 0 ||
        message == null ||
        message.messageId <= 0 ||
        message.senderId <= 0) {
      return false;
    }
    final index = state.conversations.indexWhere(
      (item) => item.conversationId == event.conversationId,
    );
    if (index < 0) return false;

    final conversation = state.conversations[index];
    final isOwnMessage = message.senderId == currentUserId;
    final updated = conversation.copyWith(
      lastMessage: ChatLastMessage.fromMessage(message),
      unreadCount: isOwnMessage ? 0 : conversation.unreadCount + 1,
      updatedAt: message.createdAt,
    );
    final conversations = <ChatConversation>[
      updated,
      for (var itemIndex = 0;
          itemIndex < state.conversations.length;
          itemIndex++)
        if (itemIndex != index) state.conversations[itemIndex],
    ];
    emit(state.copyWith(conversations: conversations));
    return true;
  }

  void _onConnectionStatus(ChatConnectionStatus status) {
    if (!isClosed) emit(state.copyWith(connectionStatus: status));
  }

  void consumeMessage() => emit(state.copyWith(clearMessage: true));

  @override
  Future<void> close() async {
    _refreshTimer?.cancel();
    _searchTimer?.cancel();
    _searchRevision++;
    await _eventSubscription.cancel();
    await _statusSubscription.cancel();
    return super.close();
  }
}
