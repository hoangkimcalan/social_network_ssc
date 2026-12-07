import 'package:equatable/equatable.dart';

enum SearchEntityType { all, post, user, question, session, subject }

extension SearchEntityTypeX on SearchEntityType {
  String get apiValue => name.toUpperCase();

  String get label => switch (this) {
        SearchEntityType.all => 'Tất cả',
        SearchEntityType.post => 'Bài viết',
        SearchEntityType.user => 'Người dùng',
        SearchEntityType.question => 'Câu hỏi',
        SearchEntityType.session => 'Phiên đề xuất',
        SearchEntityType.subject => 'Môn học',
      };
}

class GlobalSearchItem extends Equatable {
  const GlobalSearchItem({
    required this.type,
    required this.data,
    required this.relevanceScore,
  });

  final SearchEntityType type;
  final Map<String, dynamic> data;
  final double relevanceScore;

  factory GlobalSearchItem.fromJson(Map<String, dynamic> json) {
    final rawType = json['type']?.toString().toUpperCase() ?? '';
    final type = SearchEntityType.values.firstWhere(
      (item) => item.apiValue == rawType,
      orElse: () => SearchEntityType.all,
    );
    final payload = json[type.name];
    return GlobalSearchItem(
      type: type,
      data: payload is Map
          ? Map<String, dynamic>.from(payload)
          : const <String, dynamic>{},
      relevanceScore: _asDouble(json['relevance_score']),
    );
  }

  int get targetId => switch (type) {
        SearchEntityType.post => _asInt(data['post_id']),
        SearchEntityType.user => _asInt(data['user_id']),
        SearchEntityType.question => _asInt(data['question_id']),
        SearchEntityType.session => _asInt(data['session_id']),
        SearchEntityType.subject => _asInt(data['subject_id']),
        SearchEntityType.all => 0,
      };

  int get sessionId => _asInt(data['session_id']);

  String get title => switch (type) {
        SearchEntityType.post =>
          _text(data['author_name'], fallback: 'Bài viết'),
        SearchEntityType.user =>
          _text(data['full_name'], fallback: 'Người dùng'),
        SearchEntityType.question =>
          _text(data['question_code'], fallback: 'Câu hỏi'),
        SearchEntityType.session =>
          _text(data['title'], fallback: 'Phiên đề xuất'),
        SearchEntityType.subject =>
          _text(data['subject_name'], fallback: 'Môn học'),
        SearchEntityType.all => 'Kết quả',
      };

  String get subtitle => switch (type) {
        SearchEntityType.post => _text(data['content']),
        SearchEntityType.user => <String>[
            _text(data['student_lecturer_code']),
            _text(data['role']),
          ].where((item) => item.isNotEmpty).join(' · '),
        SearchEntityType.question => <String>[
            _text(data['subject_name']),
            _text(data['content']),
          ].where((item) => item.isNotEmpty).join(' · '),
        SearchEntityType.session => _text(data['content']),
        SearchEntityType.subject => _text(data['subject_code']),
        SearchEntityType.all => '',
      };

  String? get imageUrl {
    final value = type == SearchEntityType.user
        ? data['avatar_url']
        : type == SearchEntityType.post
            ? data['author_avatar_url']
            : null;
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  @override
  List<Object?> get props => <Object?>[type, data, relevanceScore];
}

class GlobalSearchPage {
  const GlobalSearchPage({
    required this.items,
    required this.hasNext,
    required this.totalHits,
    this.after,
  });

  final List<GlobalSearchItem> items;
  final bool hasNext;
  final int totalHits;
  final int? after;

  factory GlobalSearchPage.fromJson(Map<String, dynamic> json) {
    final pagination = _map(json['pagination']);
    return GlobalSearchPage(
      items: _maps(json['items'])
          .map(GlobalSearchItem.fromJson)
          .where((item) => item.type != SearchEntityType.all)
          .toList(growable: false),
      hasNext: pagination['has_next'] == true,
      totalHits: _asInt(json['total_hits']),
      after: _positiveInt(pagination['after']),
    );
  }
}

class SavedSearch extends Equatable {
  const SavedSearch({
    required this.id,
    required this.query,
    this.lastSearchedAt,
  });

  final int id;
  final String query;
  final DateTime? lastSearchedAt;

  factory SavedSearch.fromJson(Map<String, dynamic> json) => SavedSearch(
        id: _asInt(json['saved_search_id']),
        query: _text(json['query_text']),
        lastSearchedAt: DateTime.tryParse('${json['last_searched_at'] ?? ''}'),
      );

  @override
  List<Object?> get props => <Object?>[id, query, lastSearchedAt];
}

class SearchSuggestions extends Equatable {
  const SearchSuggestions({
    required this.saved,
    required this.trending,
  });

  final List<SavedSearch> saved;
  final List<String> trending;

  factory SearchSuggestions.fromJson(Map<String, dynamic> json) =>
      SearchSuggestions(
        saved: _maps(json['saved_searches'])
            .map(SavedSearch.fromJson)
            .where((item) => item.id > 0 && item.query.isNotEmpty)
            .toList(growable: false),
        trending: json['trending_searches'] is List
            ? (json['trending_searches'] as List)
                .map((item) => item.toString().trim())
                .where((item) => item.isNotEmpty)
                .toList(growable: false)
            : const <String>[],
      );

  @override
  List<Object?> get props => <Object?>[saved, trending];
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Map<String, dynamic>> _maps(Object? value) => value is List
    ? value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false)
    : const <Map<String, dynamic>>[];

int _asInt(Object? value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

int? _positiveInt(Object? value) {
  final parsed = _asInt(value);
  return parsed > 0 ? parsed : null;
}

double _asDouble(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

String _text(Object? value, {String fallback = ''}) {
  final parsed = value?.toString().trim() ?? '';
  return parsed.isEmpty ? fallback : parsed;
}
