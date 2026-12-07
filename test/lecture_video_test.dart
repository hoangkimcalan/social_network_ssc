import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socialnetwork/core/constants/api_client.dart';
import 'package:socialnetwork/core/constants/api_paths.dart';
import 'package:socialnetwork/core/utilities/token_storage.dart';
import 'package:socialnetwork/modules/lecture_video/model/lecture_video_models.dart';
import 'package:socialnetwork/modules/lecture_video/repository/lecture_video_repository.dart';
import 'package:socialnetwork/modules/lecture_video/utilities/lecture_video_formatters.dart';
import 'package:socialnetwork/modules/post/model/post_models.dart';
import 'package:socialnetwork/modules/post/repository/post_repository.dart';

void main() {
  late _LectureVideoApiClient apiClient;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    apiClient = _LectureVideoApiClient(
      TokenStorage(const FlutterSecureStorage()),
    );
  });

  tearDown(() => apiClient.close());

  test('lecture upload status parses uploaded parts and verified media', () {
    final status = LectureVideoUploadSession.fromJson(<String, dynamic>{
      'id': '550e8400-e29b-41d4-a716-446655440000',
      'part_size': 16 * 1024 * 1024,
      'uploaded_parts': <Object?>[1, '2', 0],
      'media': <String, dynamic>{
        'key': 'lecture/video.mp4',
        'url': 'https://media.example/video.mp4',
        'type': 'VIDEO',
        'duration': 120,
        'thumbnail_url': 'https://media.example/thumbnail.jpg',
      },
    });

    expect(status.uploadedParts, <int>{1, 2});
    expect(status.totalParts(40 * 1024 * 1024), 3);
    expect(status.media?.isVideo, isTrue);
    expect(status.media?.duration, 120);
    expect(
      status.media?.thumbnailUrl,
      'https://media.example/thumbnail.jpg',
    );
  });

  test('repository uses all lecture multipart endpoints and payloads',
      () async {
    final repository = LectureVideoRepository(apiClient);
    const uploadId = '550e8400-e29b-41d4-a716-446655440000';

    final started = await repository.start(
      uploadId: uploadId,
      fileName: 'bai-giang.mp4',
      contentType: 'video/mp4',
      fileSize: 20 * 1024 * 1024,
    );
    expect(apiClient.lastPutPath, ApiPaths.lectureVideoUpload(uploadId));
    expect(apiClient.lastPutData, <String, dynamic>{
      'file_name': 'bai-giang.mp4',
      'content_type': 'video/mp4',
      'file_size': 20 * 1024 * 1024,
    });
    expect(started.partSize, 16 * 1024 * 1024);

    await repository.getStatus(uploadId);
    expect(apiClient.lastGetPath, ApiPaths.lectureVideoUpload(uploadId));

    final url = await repository.requestPartUrl(
      uploadId: uploadId,
      partNumber: 2,
    );
    expect(
      apiClient.lastPostPath,
      ApiPaths.lectureVideoUploadPart(uploadId, 2),
    );
    expect(url, 'https://r2.example/upload-part');

    final media = await repository.complete(uploadId);
    expect(
      apiClient.lastPostPath,
      ApiPaths.completeLectureVideoUpload(uploadId),
    );
    expect(media.objectKey, 'lecture/video.mp4');
    expect(media.isVideo, isTrue);

    await repository.cancel(uploadId);
    expect(
        apiClient.deletedNoContentPath, ApiPaths.lectureVideoUpload(uploadId));
  });

  test('learning video post sends subject, type and complete media item',
      () async {
    final preferences = await SharedPreferences.getInstance();
    final repository = PostRepository(apiClient, preferences);
    const media = PostMedia(
      objectKey: 'lecture/video.mp4',
      url: 'https://media.example/video.mp4',
      type: 'VIDEO',
      duration: 180,
      thumbnailUrl: 'https://media.example/thumb.jpg',
    );

    await repository.createLearningVideoPost(
      content: 'Bài giảng chương 1',
      media: media,
      subjectId: 7,
    );

    expect(apiClient.lastPostPath, ApiPaths.posts);
    expect(apiClient.lastPostData?['post_type'], 'LEARNING_VIDEO');
    expect(apiClient.lastPostData?['subject_id'], 7);
    final sentMedia = apiClient.lastPostData?['media_urls'] as List<dynamic>;
    expect((sentMedia.single as Map<String, dynamic>)['duration'], 180);
    expect(
      (sentMedia.single as Map<String, dynamic>)['thumbnail_url'],
      'https://media.example/thumb.jpg',
    );
  });

  test('formats large lecture video size without overflow', () {
    expect(formatFileBytes(512), '512 B');
    expect(formatFileBytes(16 * 1024 * 1024), '16.0 MiB');
    expect(formatFileBytes(2 * 1024 * 1024 * 1024), '2.00 GiB');
  });
}

class _LectureVideoApiClient extends ApiClient {
  _LectureVideoApiClient(TokenStorage storage) : super(tokenStorage: storage);

  String? lastGetPath;
  String? lastPutPath;
  Map<String, dynamic>? lastPutData;
  String? lastPostPath;
  Map<String, dynamic>? lastPostData;
  String? deletedNoContentPath;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) async {
    lastGetPath = path;
    return _success(_statusData());
  }

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Object? data,
    bool requiresAuth = true,
  }) async {
    lastPutPath = path;
    lastPutData = data is Map ? Map<String, dynamic>.from(data) : null;
    return _success(_statusData());
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    String? contentType,
    bool requiresAuth = true,
  }) async {
    lastPostPath = path;
    lastPostData = data is Map ? Map<String, dynamic>.from(data) : null;
    if (path.contains('/parts/')) {
      return _success(<String, dynamic>{
        'upload_url': 'https://r2.example/upload-part',
      });
    }
    if (path.endsWith('/complete')) {
      return _success(_mediaData());
    }
    if (path == ApiPaths.posts) {
      return _success(<String, dynamic>{
        'post_id': 77,
        'content': data is Map ? data['content'] : '',
        'author': <String, dynamic>{
          'user_id': 2,
          'full_name': 'Giảng viên',
          'role': 'LECTURER',
        },
        'media_urls': data is Map ? data['media_urls'] : <Object?>[],
        'react_count': 0,
        'comment_count': 0,
      });
    }
    throw StateError('Unexpected POST $path');
  }

  @override
  Future<void> deleteNoContent(
    String path, {
    Object? data,
    bool requiresAuth = true,
  }) async {
    deletedNoContentPath = path;
  }

  Map<String, dynamic> _statusData() => <String, dynamic>{
        'id': '550e8400-e29b-41d4-a716-446655440000',
        'part_size': 16 * 1024 * 1024,
        'uploaded_parts': <int>[1],
      };

  Map<String, dynamic> _mediaData() => <String, dynamic>{
        'key': 'lecture/video.mp4',
        'url': 'https://media.example/video.mp4',
        'type': 'VIDEO',
        'size': 20 * 1024 * 1024,
        'name': 'bai-giang.mp4',
      };

  Map<String, dynamic> _success(Object? data) => <String, dynamic>{
        'code': '1000',
        'message': 'SUCCESS',
        'data': data,
      };
}
