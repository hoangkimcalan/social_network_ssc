import 'package:equatable/equatable.dart';

import '../model/user_search_models.dart';

enum UserSearchStatus { initial, loading, success, failure }

class UserSearchState extends Equatable {
  const UserSearchState({
    this.status = UserSearchStatus.initial,
    this.query = '',
    this.results = const <UserSearchResult>[],
    this.hasNext = false,
    this.isLoadingMore = false,
    this.nextAfter,
    this.message,
  });

  final UserSearchStatus status;
  final String query;
  final List<UserSearchResult> results;
  final bool hasNext;
  final bool isLoadingMore;
  final int? nextAfter;
  final String? message;

  UserSearchState copyWith({
    UserSearchStatus? status,
    String? query,
    List<UserSearchResult>? results,
    bool? hasNext,
    bool? isLoadingMore,
    int? nextAfter,
    String? message,
    bool clearNextAfter = false,
    bool clearMessage = false,
  }) {
    return UserSearchState(
      status: status ?? this.status,
      query: query ?? this.query,
      results: results ?? this.results,
      hasNext: hasNext ?? this.hasNext,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      nextAfter: clearNextAfter ? null : nextAfter ?? this.nextAfter,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        query,
        results,
        hasNext,
        isLoadingMore,
        nextAfter,
        message,
      ];
}
