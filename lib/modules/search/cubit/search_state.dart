import 'package:equatable/equatable.dart';

import '../model/search_models.dart';

enum SearchStatus { initial, loading, success, failure }

class SearchState extends Equatable {
  const SearchState({
    this.status = SearchStatus.initial,
    this.query = '',
    this.type = SearchEntityType.all,
    this.items = const <GlobalSearchItem>[],
    this.saved = const <SavedSearch>[],
    this.trending = const <String>[],
    this.hasNext = false,
    this.isLoadingMore = false,
    this.totalHits = 0,
    this.after,
    this.message,
  });

  final SearchStatus status;
  final String query;
  final SearchEntityType type;
  final List<GlobalSearchItem> items;
  final List<SavedSearch> saved;
  final List<String> trending;
  final bool hasNext;
  final bool isLoadingMore;
  final int totalHits;
  final int? after;
  final String? message;

  SearchState copyWith({
    SearchStatus? status,
    String? query,
    SearchEntityType? type,
    List<GlobalSearchItem>? items,
    List<SavedSearch>? saved,
    List<String>? trending,
    bool? hasNext,
    bool? isLoadingMore,
    int? totalHits,
    int? after,
    bool clearAfter = false,
    String? message,
    bool clearMessage = false,
  }) =>
      SearchState(
        status: status ?? this.status,
        query: query ?? this.query,
        type: type ?? this.type,
        items: items ?? this.items,
        saved: saved ?? this.saved,
        trending: trending ?? this.trending,
        hasNext: hasNext ?? this.hasNext,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        totalHits: totalHits ?? this.totalHits,
        after: clearAfter ? null : after ?? this.after,
        message: clearMessage ? null : message ?? this.message,
      );

  @override
  List<Object?> get props => <Object?>[
        status,
        query,
        type,
        items,
        saved,
        trending,
        hasNext,
        isLoadingMore,
        totalHits,
        after,
        message,
      ];
}
