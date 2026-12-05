import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/user_search_models.dart';
import '../repository/user_repository.dart';
import 'user_search_state.dart';

class UserSearchCubit extends Cubit<UserSearchState> {
  UserSearchCubit(this._repository) : super(const UserSearchState());

  final UserRepository _repository;
  Timer? _debounce;
  int _revision = 0;

  void queryChanged(String value) {
    final query = value.trim();
    _debounce?.cancel();
    final revision = ++_revision;
    if (query.isEmpty) {
      emit(const UserSearchState());
      return;
    }
    emit(UserSearchState(
      status: UserSearchStatus.loading,
      query: query,
    ));
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => unawaited(_loadFirstPage(query, revision)),
    );
  }

  Future<void> searchImmediately(String value) async {
    final query = value.trim();
    _debounce?.cancel();
    final revision = ++_revision;
    if (query.isEmpty) {
      emit(const UserSearchState());
      return;
    }
    emit(UserSearchState(
      status: UserSearchStatus.loading,
      query: query,
    ));
    await _loadFirstPage(query, revision);
  }

  Future<void> retry() => searchImmediately(state.query);

  Future<void> loadMore() async {
    if (!state.hasNext || state.isLoadingMore || state.nextAfter == null) {
      return;
    }
    final query = state.query;
    final revision = _revision;
    emit(state.copyWith(isLoadingMore: true, clearMessage: true));
    try {
      final page = await _repository.searchUsers(
        query: query,
        after: state.nextAfter,
      );
      if (isClosed || revision != _revision || query != state.query) return;
      final merged = <int, UserSearchResult>{
        for (final user in state.results) user.userId: user,
        for (final user in page.items) user.userId: user,
      }.values.toList(growable: false);
      emit(state.copyWith(
        status: UserSearchStatus.success,
        results: merged,
        hasNext: page.hasNext,
        isLoadingMore: false,
        nextAfter: page.nextAfter,
        clearNextAfter: page.nextAfter == null,
      ));
    } on ApiException catch (error) {
      if (isClosed || revision != _revision) return;
      emit(state.copyWith(isLoadingMore: false, message: error.message));
    } on Object {
      if (isClosed || revision != _revision) return;
      emit(state.copyWith(
        isLoadingMore: false,
        message: 'Không thể tải thêm kết quả tìm kiếm.',
      ));
    }
  }

  Future<void> _loadFirstPage(String query, int revision) async {
    try {
      final page = await _repository.searchUsers(query: query);
      if (isClosed || revision != _revision || query != state.query) return;
      emit(UserSearchState(
        status: UserSearchStatus.success,
        query: query,
        results: page.items,
        hasNext: page.hasNext,
        nextAfter: page.nextAfter,
      ));
    } on ApiException catch (error) {
      if (isClosed || revision != _revision) return;
      emit(UserSearchState(
        status: UserSearchStatus.failure,
        query: query,
        message: error.message,
      ));
    } on Object {
      if (isClosed || revision != _revision) return;
      emit(UserSearchState(
        status: UserSearchStatus.failure,
        query: query,
        message: 'Không thể tìm kiếm người dùng.',
      ));
    }
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
