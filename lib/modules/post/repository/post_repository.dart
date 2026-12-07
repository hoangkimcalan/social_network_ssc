import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../model/post_models.dart';

class PostRepository {
  const PostRepository(this._apiClient, this._preferences);

  final ApiClient _apiClient;
  final SharedPreferences _preferences;

  Future<CursorPage<SocialPost>> getFeed({
    String? after,
    int limit = 15,
    int? userId,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.activityFeeds,
      queryParameters: <String, dynamic>{
        'limit': limit,
        if (after != null) 'after': after,
      },
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    final rawItems = data['items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map>()
            .where((item) {
              return item['target_type']?.toString().toUpperCase() == 'POST';
            })
            .map((item) {
              return SocialPost.fromFeedJson(Map<String, dynamic>.from(item));
            })
            .where((post) => post.postId > 0)
            .toList(growable: false)
        : const <SocialPost>[];
    if (after == null && userId != null && userId > 0) {
      await saveCachedFeed(userId, items);
    }
    return CursorPage<SocialPost>(
      items: items,
      after: _after(data),
      hasNext: _hasNext(data),
    );
  }

  List<SocialPost> getCachedFeed(int userId) {
    if (userId <= 0) return const <SocialPost>[];
    final raw = _preferences.getString(_feedCacheKey(userId));
    if (raw == null || raw.isEmpty) return const <SocialPost>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <SocialPost>[];
      return decoded
          .whereType<Map>()
          .map((item) => SocialPost.fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false);
    } on Object {
      _preferences.remove(_feedCacheKey(userId));
      return const <SocialPost>[];
    }
  }

  Future<void> saveCachedFeed(int userId, List<SocialPost> posts) async {
    if (userId <= 0) return;
    await _preferences.setString(
      _feedCacheKey(userId),
      jsonEncode(posts.map((item) => item.toCacheJson()).toList()),
    );
  }

  Future<void> clearCachedFeeds() => _invalidateFeedCaches();

  Future<SocialPost> getPost(int postId) async {
    final response = await _apiClient.get(ApiPaths.postById(postId));
    return SocialPost.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<CursorPage<SocialPost>> getMyPosts({
    String? after,
    int limit = 20,
  }) {
    return _getPostPage(ApiPaths.myPosts, after: after, limit: limit);
  }

  Future<CursorPage<SocialPost>> getUserPosts({
    required int userId,
    String? after,
    int limit = 20,
  }) {
    return _getPostPage(
      ApiPaths.userPosts(userId),
      after: after,
      limit: limit,
    );
  }

  Future<CursorPage<SocialPost>> getVideoPosts({
    int? subjectId,
    String? after,
    int limit = 20,
  }) {
    return _getPostPage(
      ApiPaths.videoPosts,
      after: after,
      limit: limit,
      extraQuery: <String, dynamic>{
        if (subjectId != null) 'subject_id': subjectId,
      },
    );
  }

  Future<void> updateLecturerNote({
    required int postId,
    required String note,
  }) async {
    final response = await _apiClient.put(
      '${ApiPaths.postById(postId)}/lecturer-notes',
      data: <String, dynamic>{'content': note.trim()},
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<SocialPost> createPost({
    required String content,
    required List<PostMedia> media,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.posts,
      data: <String, dynamic>{
        'content': content.trim(),
        'media_urls': media.map((item) => item.toJson()).toList(),
        'visibility': 'PUBLIC',
        'post_type': 'SOCIAL_POST',
      },
    );
    final post = SocialPost.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
    await _invalidateFeedCaches();
    return post;
  }

  Future<SocialPost> createLearningVideoPost({
    required String content,
    required PostMedia media,
    required int subjectId,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.posts,
      data: <String, dynamic>{
        'content': content.trim(),
        'media_urls': <Map<String, dynamic>>[media.toJson()],
        'visibility': 'PUBLIC',
        'subject_id': subjectId,
        'post_type': 'LEARNING_VIDEO',
      },
    );
    final post = SocialPost.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
    await _invalidateFeedCaches();
    return post;
  }

  Future<SocialPost> updatePost({
    required int postId,
    required String content,
    required List<PostMedia> media,
  }) async {
    final response = await _apiClient.put(
      ApiPaths.postById(postId),
      data: <String, dynamic>{
        'content': content.trim(),
        'media_urls': media.map((item) => item.toJson()).toList(),
        'visibility': 'PUBLIC',
      },
    );
    final post = SocialPost.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
    await _invalidateFeedCaches();
    return post;
  }

  Future<void> deletePost(int postId) async {
    final response = await _apiClient.delete(ApiPaths.postById(postId));
    ApiEnvelope.fromJson(response).requireSuccess();
    await _invalidateFeedCaches();
  }

  Future<PostMedia> uploadPostImage({
    required List<int> bytes,
    required String fileName,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.mediaUpload,
      queryParameters: const <String, dynamic>{'purpose': 'POST'},
      contentType: Headers.multipartFormDataContentType,
      data: FormData.fromMap(<String, dynamic>{
        'file': MultipartFile.fromBytes(bytes, filename: fileName),
      }),
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    final media = PostMedia.fromJson(<String, dynamic>{
      ...data,
      'key': data['object_key'],
      'type': data['media_type'] ?? 'IMAGE',
      'size': data['file_size'],
      'name': fileName,
    });
    if (media.url.isEmpty) {
      throw const FormatException('Máy chủ không trả về URL ảnh.');
    }
    return media;
  }

  Future<CursorPage<PostComment>> getComments({
    required int postId,
    String? after,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.comments,
      queryParameters: <String, dynamic>{
        'target_type': 'POST',
        'target_id': postId,
        'sort': 'OLDEST',
        'limit': limit,
        if (after != null) 'after': after,
      },
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    final rawItems = data['items'];
    return CursorPage<PostComment>(
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((item) => PostComment.fromJson(
                    Map<String, dynamic>.from(item),
                  ))
              .toList(growable: false)
          : const <PostComment>[],
      after: _after(data),
      hasNext: _hasNext(data),
    );
  }

  Future<PostComment> createComment({
    required int postId,
    required String content,
    int? parentCommentId,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.comments,
      data: <String, dynamic>{
        'target_type': 'POST',
        'target_id': postId,
        'content': content.trim(),
        if (parentCommentId != null) 'parent_comment_id': parentCommentId,
      },
    );
    return PostComment.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<void> deleteComment(int commentId) async {
    final response = await _apiClient.delete(ApiPaths.commentById(commentId));
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<({bool reacted, int count})> toggleLike({
    required int postId,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.reactions,
      data: <String, dynamic>{
        'target_type': 'POST',
        'target_id': postId,
        'reaction_type': 'LIKE',
      },
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    final myReaction = data['my_reaction']?.toString();
    final total = data['total_count'];
    final result = (
      reacted: myReaction == 'LIKE',
      count: total is num ? total.toInt() : int.tryParse('$total') ?? 0,
    );
    await _invalidateFeedCaches();
    return result;
  }

  Future<CursorPage<SocialPost>> _getPostPage(
    String path, {
    String? after,
    required int limit,
    Map<String, dynamic> extraQuery = const <String, dynamic>{},
  }) async {
    final response = await _apiClient.get(
      path,
      queryParameters: <String, dynamic>{
        ...extraQuery,
        'limit': limit,
        if (after != null) 'after': after,
      },
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    final rawItems = data['items'];
    return CursorPage<SocialPost>(
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((item) => SocialPost.fromJson(
                    Map<String, dynamic>.from(item),
                  ))
              .toList(growable: false)
          : const <SocialPost>[],
      after: _after(data),
      hasNext: _hasNext(data),
    );
  }

  String? _after(Map<String, dynamic> data) {
    final pagination = data['pagination'];
    if (pagination is Map) {
      final value = pagination['after'];
      if (value != null && value.toString().isNotEmpty) return value.toString();
    }
    final cursor = data['next_cursor'];
    return cursor?.toString().isNotEmpty == true ? cursor.toString() : null;
  }

  bool _hasNext(Map<String, dynamic> data) {
    final pagination = data['pagination'];
    return pagination is Map && pagination['has_next'] == true;
  }

  String _feedCacheKey(int userId) => 'home_feed_cache_v2_$userId';

  Future<void> _invalidateFeedCaches() async {
    final keys = _preferences
        .getKeys()
        .where((key) => key.startsWith('home_feed_cache_'));
    await Future.wait<bool>(keys.map(_preferences.remove));
  }
}
