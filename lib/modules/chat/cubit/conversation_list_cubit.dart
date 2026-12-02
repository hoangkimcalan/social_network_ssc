import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/chat_models.dart';
import '../repository/chat_repository.dart';
import 'conversation_list_state.dart';

class ConversationListCubit extends Cubit<ConversationListState> {
  ConversationListCubit(this._repository)
      : super(ConversationListState(
          connectionStatus: _repository.isRealtimeConnected
              ? ChatConnectionStatus.connected
              : ChatConnectionStatus.disconnected,
        )) {
    _eventSubscription = _repository.realtimeEvents.listen(_onRealtimeEvent);
    _statusSubscription =
        _repository.connectionStatuses.listen(_onConnectionStatus);
  }

  final ChatRepository _repository;
  late final StreamSubscription<ChatRealtimeEvent> _eventSubscription;
  late final StreamSubscription<ChatConnectionStatus> _statusSubscription;
  Timer? _refreshTimer;

  Future<void> load({bool refresh = false}) async {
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
      emit(state.copyWith(
        status: state.conversations.isEmpty
            ? ConversationListStatus.failure
            : ConversationListStatus.success,
        message: error.message,
      ));
    } on Object {
      emit(state.copyWith(
        status: state.conversations.isEmpty
            ? ConversationListStatus.failure
            : ConversationListStatus.success,
        message: 'Không thể tải danh sách cuộc trò chuyện.',
      ));
    }
  }

  Future<void> loadMore() async {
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
      emit(state.copyWith(
        status: ConversationListStatus.success,
        conversations: merged,
        presence: presence,
        hasNext: page.hasNext,
        nextCursor: page.nextCursor,
        isLoadingMore: false,
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(isLoadingMore: false, message: error.message));
    } on Object {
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
    _refreshTimer?.cancel();
    _refreshTimer = Timer(const Duration(milliseconds: 350), () {
      if (!isClosed) unawaited(load(refresh: true));
    });
  }

  void _onConnectionStatus(ChatConnectionStatus status) {
    if (!isClosed) emit(state.copyWith(connectionStatus: status));
  }

  void consumeMessage() => emit(state.copyWith(clearMessage: true));

  @override
  Future<void> close() async {
    _refreshTimer?.cancel();
    await _eventSubscription.cancel();
    await _statusSubscription.cancel();
    return super.close();
  }
}
