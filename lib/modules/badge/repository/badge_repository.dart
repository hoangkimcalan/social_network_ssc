import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../model/badge_models.dart';

class BadgeRepository {
  const BadgeRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<BadgeDefinition>> getCatalog({bool admin = false}) async {
    final response = await _apiClient.get(
      admin ? ApiPaths.adminBadges : ApiPaths.badges,
    );
    return ApiEnvelope.fromJson(response)
        .requireDataList()
        .whereType<Map>()
        .map(
            (item) => BadgeDefinition.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  Future<BadgeDefinition> getBadge(int badgeId) async {
    final response = await _apiClient.get(ApiPaths.badgeById(badgeId));
    return BadgeDefinition.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<List<EarnedBadge>> getMyBadges() => _getUserBadges(ApiPaths.myBadges);

  Future<List<EarnedBadge>> getUserBadges(int userId) =>
      _getUserBadges(ApiPaths.userBadges(userId));

  Future<List<EarnedBadge>> _getUserBadges(String path) async {
    final response = await _apiClient.get(path);
    return ApiEnvelope.fromJson(response)
        .requireDataList()
        .whereType<Map>()
        .map((item) => EarnedBadge.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  Future<BadgeDefinition> createBadge(SaveBadgeRequest request) async {
    final response = await _apiClient.post(
      ApiPaths.adminBadges,
      data: request.toJson(),
    );
    return BadgeDefinition.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<BadgeDefinition> updateBadge(
    int badgeId,
    SaveBadgeRequest request,
  ) async {
    final response = await _apiClient.put(
      ApiPaths.adminBadgeById(badgeId),
      data: request.toJson(),
    );
    return BadgeDefinition.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<void> deactivateBadge(int badgeId) async {
    final response = await _apiClient.delete(ApiPaths.adminBadgeById(badgeId));
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<BadgeAccountPage> searchAccounts({
    required int badgeId,
    required bool holders,
    String query = '',
    int? after,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.adminBadgeAccounts(badgeId),
      queryParameters: <String, dynamic>{
        'holders': holders,
        if (query.trim().isNotEmpty) 'query': query.trim(),
        if (after != null) 'after': after,
      },
    );
    return BadgeAccountPage.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<void> grantBadge({
    required int badgeId,
    required List<int> userIds,
    String? reason,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.grantBadge(badgeId),
      data: <String, dynamic>{
        'user_ids': userIds,
        if (reason?.trim().isNotEmpty == true) 'reason': reason!.trim(),
      },
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> revokeBadge({
    required int badgeId,
    required List<int> userIds,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.revokeBadge(badgeId),
      data: <String, dynamic>{'user_ids': userIds},
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }
}
