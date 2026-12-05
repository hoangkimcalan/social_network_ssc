import 'package:dio/dio.dart';

import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../model/profile_media_upload.dart';
import '../model/update_profile_request.dart';
import '../model/user_profile.dart';
import '../model/user_search_models.dart';

class UserRepository {
  const UserRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<UserProfile> getCurrentUser() async {
    final response = await _apiClient.get(ApiPaths.currentUser);
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return UserProfile.fromJson(data);
  }

  Future<UserProfile> getUserById(int userId) async {
    final response = await _apiClient.get(ApiPaths.userById(userId));
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return UserProfile.fromJson(data);
  }

  Future<UserSearchPage> searchUsers({
    required String query,
    int? after,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.globalSearch,
      queryParameters: <String, dynamic>{
        'query': query,
        'type': 'USER',
        'limit': limit,
        if (after != null && after > 0) 'after': after,
      },
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return UserSearchPage.fromJson(data);
  }

  Future<UserProfile> updateCurrentUser(UpdateProfileRequest request) async {
    final response = await _apiClient.put(
      ApiPaths.currentUser,
      data: request.toJson(),
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return UserProfile.fromJson(data);
  }

  Future<ProfileMediaUpload> uploadProfileImage({
    required List<int> bytes,
    required String fileName,
    required ProfileMediaPurpose purpose,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.mediaUpload,
      queryParameters: <String, dynamic>{'purpose': purpose.apiValue},
      contentType: Headers.multipartFormDataContentType,
      data: FormData.fromMap(<String, dynamic>{
        'file': MultipartFile.fromBytes(bytes, filename: fileName),
      }),
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    final result = ProfileMediaUpload.fromJson(data);
    if (result.url.isEmpty) {
      throw const FormatException('Máy chủ không trả về URL ảnh.');
    }
    return result;
  }

  Future<void> sendFriendRequest(int userId) async {
    final response = await _apiClient.post(
      ApiPaths.friendRequest,
      data: <String, dynamic>{'addressee_id': userId},
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> acceptFriendRequest(int userId) async {
    final response = await _apiClient.post(
      ApiPaths.acceptFriendRequest,
      data: <String, dynamic>{'requester_id': userId},
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> declineFriendRequest(int userId) async {
    final response = await _apiClient.post(
      ApiPaths.declineFriendRequest,
      data: <String, dynamic>{'requester_id': userId},
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<FriendRequestDirection> getFriendRequestDirection(int userId) async {
    final sentResponse = await _apiClient.get(
      ApiPaths.sentFriendRequests,
      queryParameters: const <String, dynamic>{'limit': 50},
    );
    final sentData = ApiEnvelope.fromJson(sentResponse).requireDataMap();
    if (_containsRequestUser(sentData, 'receiver', userId)) {
      return FriendRequestDirection.sent;
    }

    final receivedResponse = await _apiClient.get(
      ApiPaths.receivedFriendRequests,
      queryParameters: const <String, dynamic>{'limit': 50},
    );
    final receivedData =
        ApiEnvelope.fromJson(receivedResponse).requireDataMap();
    if (_containsRequestUser(receivedData, 'requester', userId)) {
      return FriendRequestDirection.received;
    }
    return FriendRequestDirection.unknown;
  }

  Future<void> cancelFriendRequest(int userId) async {
    final response = await _apiClient.delete(
      ApiPaths.cancelFriendRequest(userId),
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> unfriend(int userId) async {
    final response = await _apiClient.delete(ApiPaths.unfriend(userId));
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  bool _containsRequestUser(
    Map<String, dynamic> data,
    String partyKey,
    int userId,
  ) {
    final items = data['items'];
    if (items is! List) {
      return false;
    }
    return items.whereType<Map>().any((item) {
      final party = item[partyKey];
      if (party is! Map) {
        return false;
      }
      final rawId = party['user_id'];
      final parsedId =
          rawId is num ? rawId.toInt() : int.tryParse(rawId?.toString() ?? '');
      return parsedId == userId;
    });
  }
}
