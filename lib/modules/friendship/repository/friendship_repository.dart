import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../model/friendship_models.dart';

class FriendshipRepository {
  const FriendshipRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<FriendUser>> getFriends() async {
    final response = await _apiClient.get(
      ApiPaths.friendships,
      queryParameters: const <String, dynamic>{'limit': 50},
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    final items = data['items'];
    return items is List
        ? items
            .whereType<Map>()
            .map((item) => FriendUser.fromJson(
                  Map<String, dynamic>.from(item),
                ))
            .toList(growable: false)
        : const <FriendUser>[];
  }

  Future<List<FriendRequestItem>> getReceivedRequests() async {
    final response = await _apiClient.get(
      ApiPaths.receivedFriendRequests,
      queryParameters: const <String, dynamic>{'limit': 50},
    );
    return _requests(response, incoming: true);
  }

  Future<List<FriendRequestItem>> getSentRequests() async {
    final response = await _apiClient.get(
      ApiPaths.sentFriendRequests,
      queryParameters: const <String, dynamic>{'limit': 50},
    );
    return _requests(response, incoming: false);
  }

  Future<void> accept(int requesterId) => _post(
        ApiPaths.acceptFriendRequest,
        <String, dynamic>{'requester_id': requesterId},
      );

  Future<void> decline(int requesterId) => _post(
        ApiPaths.declineFriendRequest,
        <String, dynamic>{'requester_id': requesterId},
      );

  Future<void> cancel(int receiverId) async {
    final response = await _apiClient.delete(
      ApiPaths.cancelFriendRequest(receiverId),
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> unfriend(int friendId) async {
    final response = await _apiClient.delete(ApiPaths.unfriend(friendId));
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> _post(String path, Map<String, dynamic> data) async {
    final response = await _apiClient.post(path, data: data);
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  List<FriendRequestItem> _requests(
    Map<String, dynamic> response, {
    required bool incoming,
  }) {
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    final items = data['items'];
    return items is List
        ? items
            .whereType<Map>()
            .map((item) => FriendRequestItem.fromJson(
                  Map<String, dynamic>.from(item),
                  incoming: incoming,
                ))
            .toList(growable: false)
        : const <FriendRequestItem>[];
  }
}
