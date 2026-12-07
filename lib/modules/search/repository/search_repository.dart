import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../model/search_models.dart';

class SearchRepository {
  const SearchRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<GlobalSearchPage> search({
    required String query,
    SearchEntityType type = SearchEntityType.all,
    int? after,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.globalSearch,
      queryParameters: <String, dynamic>{
        'query': query.trim(),
        'type': type.apiValue,
        'limit': limit,
        if (after != null) 'after': after,
      },
    );
    return GlobalSearchPage.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<SearchSuggestions> getSuggestions() async {
    final response = await _apiClient.get(ApiPaths.savedSearches);
    return SearchSuggestions.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<void> recordSearch(String query) async {
    final response = await _apiClient.post(
      ApiPaths.savedSearches,
      data: <String, dynamic>{'query': query.trim()},
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> deleteSavedSearch(int id) async {
    final response = await _apiClient.delete(ApiPaths.savedSearchById(id));
    ApiEnvelope.fromJson(response).requireSuccess();
  }
}
