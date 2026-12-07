import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/search_models.dart';
import '../repository/search_repository.dart';
import 'search_state.dart';

class SearchCubit extends Cubit<SearchState> {
  SearchCubit(this._repository) : super(const SearchState());

  final SearchRepository _repository;
  Timer? _debounce;
  int _revision = 0;

  Future<void> loadSuggestions() async {
    try {
      final suggestions = await _repository.getSuggestions();
      emit(state.copyWith(
        saved: suggestions.saved,
        trending: suggestions.trending,
      ));
    } on Object {
      // Search remains usable even if history is temporarily unavailable.
    }
  }

  void queryChanged(String value) {
    final query = value.trim();
    _debounce?.cancel();
    if (query.isEmpty) {
      ++_revision;
      emit(state.copyWith(
        status: SearchStatus.initial,
        query: '',
        type: SearchEntityType.user,
        items: const <GlobalSearchItem>[],
        hasNext: false,
        totalHits: 0,
        clearAfter: true,
        clearMessage: true,
      ));
      return;
    }
    if (query.length < 2) {
      ++_revision;
      emit(state.copyWith(
        status: SearchStatus.initial,
        query: query,
        items: const <GlobalSearchItem>[],
        hasNext: false,
        totalHits: 0,
        clearAfter: true,
        clearMessage: true,
      ));
      return;
    }
    final revision = ++_revision;
    final type = state.type == SearchEntityType.post
        ? SearchEntityType.post
        : SearchEntityType.user;
    emit(state.copyWith(
      status: SearchStatus.loading,
      query: query,
      type: type,
      items: const <GlobalSearchItem>[],
      hasNext: false,
      totalHits: 0,
      clearAfter: true,
      clearMessage: true,
    ));
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => unawaited(_load(query, revision)),
    );
  }

  Future<void> submit(
    String value, {
    SearchEntityType type = SearchEntityType.user,
  }) async {
    final query = value.trim();
    if (query.length < 2) return;
    _debounce?.cancel();
    final revision = ++_revision;
    emit(state.copyWith(
      status: SearchStatus.loading,
      query: query,
      type: type,
      items: const <GlobalSearchItem>[],
      hasNext: false,
      totalHits: 0,
      clearAfter: true,
      clearMessage: true,
    ));
    await _load(query, revision);
    try {
      await _repository.recordSearch(query);
      await loadSuggestions();
    } on Object {
      // Recording history must not replace valid search results with an error.
    }
  }

  Future<void> changeType(SearchEntityType type) async {
    if (type != SearchEntityType.user && type != SearchEntityType.post) return;
    if (type == state.type) return;
    _debounce?.cancel();
    if (state.query.length < 2) {
      emit(state.copyWith(type: type));
      return;
    }
    final revision = ++_revision;
    emit(state.copyWith(
      type: type,
      status: SearchStatus.loading,
      items: const <GlobalSearchItem>[],
      hasNext: false,
      totalHits: 0,
      clearAfter: true,
      clearMessage: true,
    ));
    await _load(state.query, revision);
  }

  Future<void> loadMore() async {
    if (!state.hasNext || state.after == null || state.isLoadingMore) return;
    emit(state.copyWith(isLoadingMore: true, clearMessage: true));
    try {
      final page = await _repository.search(
        query: state.query,
        type: state.type,
        after: state.after,
      );
      emit(state.copyWith(
        status: SearchStatus.success,
        items: <GlobalSearchItem>[...state.items, ...page.items],
        hasNext: page.hasNext,
        after: page.after,
        clearAfter: page.after == null,
        isLoadingMore: false,
        totalHits: page.totalHits,
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(isLoadingMore: false, message: error.message));
    }
  }

  Future<void> deleteSaved(int id) async {
    try {
      await _repository.deleteSavedSearch(id);
      emit(state.copyWith(
        saved: state.saved.where((item) => item.id != id).toList(),
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(message: error.message));
    }
  }

  Future<void> _load(String query, int revision) async {
    try {
      final page = await _repository.search(query: query, type: state.type);
      if (revision != _revision || isClosed) return;
      emit(state.copyWith(
        status: SearchStatus.success,
        items: page.items,
        hasNext: page.hasNext,
        after: page.after,
        clearAfter: page.after == null,
        totalHits: page.totalHits,
        clearMessage: true,
      ));
    } on ApiException catch (error) {
      if (revision != _revision || isClosed) return;
      emit(
          state.copyWith(status: SearchStatus.failure, message: error.message));
    } on Object {
      if (revision != _revision || isClosed) return;
      emit(state.copyWith(
        status: SearchStatus.failure,
        message: 'Không thể tìm kiếm lúc này.',
      ));
    }
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
