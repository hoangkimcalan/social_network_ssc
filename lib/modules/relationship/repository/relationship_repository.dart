import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../model/relationship_models.dart';

class RelationshipRepository {
  const RelationshipRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<RelationshipPage> getFollowers({String? cursor}) => _getPage(
        ApiPaths.followers,
        cursor: cursor,
        totalKey: 'total_followers',
        parser: RelationshipUser.fromFollowerJson,
      );

  Future<RelationshipPage> getFollowing({String? cursor}) => _getPage(
        ApiPaths.following,
        cursor: cursor,
        totalKey: 'total_following',
        parser: RelationshipUser.fromFollowingJson,
      );

  Future<RelationshipPage> getBlockedUsers({String? cursor}) => _getPage(
        ApiPaths.blocks,
        cursor: cursor,
        totalKey: 'total_blocked',
        parser: RelationshipUser.fromBlockedJson,
      );

  Future<void> follow(int targetUserId) => _post(
        ApiPaths.followUser(targetUserId),
      );

  Future<void> unfollow(int targetUserId) => _delete(
        ApiPaths.followUser(targetUserId),
      );

  Future<void> block(int targetUserId) => _post(
        ApiPaths.blockUser(targetUserId),
      );

  Future<void> unblock(int targetUserId) => _delete(
        ApiPaths.blockUser(targetUserId),
      );

  Future<RelationshipPage> _getPage(
    String path, {
    required String totalKey,
    required RelationshipUser Function(Map<String, dynamic>) parser,
    String? cursor,
  }) async {
    final response = await _apiClient.get(
      path,
      queryParameters: <String, dynamic>{
        'limit': 20,
        if (cursor?.isNotEmpty == true) 'cursor': cursor,
      },
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return RelationshipPage.fromJson(
      data,
      itemParser: parser,
      totalKey: totalKey,
    );
  }

  Future<void> _post(String path) async {
    final response = await _apiClient.post(path);
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> _delete(String path) async {
    final response = await _apiClient.delete(path);
    ApiEnvelope.fromJson(response).requireSuccess();
  }
}
