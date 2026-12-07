import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../../../core/constants/api_response_codes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/error_response.dart';
import '../../post/model/post_models.dart';
import '../model/lecture_video_models.dart';

class LectureVideoRepository {
  LectureVideoRepository(this._apiClient, {Dio? uploadClient})
      : _uploadClient = uploadClient ??
            Dio(BaseOptions(
              connectTimeout: AppConstants.connectTimeout,
              sendTimeout: AppConstants.lecturePartUploadTimeout,
              receiveTimeout: AppConstants.lecturePartUploadTimeout,
              responseType: ResponseType.plain,
            ));

  final ApiClient _apiClient;
  final Dio _uploadClient;

  Future<LectureVideoUploadSession> getStatus(String uploadId) async {
    final response = await _apiClient.get(
      ApiPaths.lectureVideoUpload(uploadId),
    );
    return LectureVideoUploadSession.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<LectureVideoUploadSession> start({
    required String uploadId,
    required String fileName,
    required String contentType,
    required int fileSize,
  }) async {
    final response = await _apiClient.put(
      ApiPaths.lectureVideoUpload(uploadId),
      data: <String, dynamic>{
        'file_name': fileName,
        'content_type': contentType,
        'file_size': fileSize,
      },
    );
    return LectureVideoUploadSession.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<String> requestPartUrl({
    required String uploadId,
    required int partNumber,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.lectureVideoUploadPart(uploadId, partNumber),
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    final url = data['upload_url']?.toString() ?? '';
    if (url.isEmpty) {
      throw const ApiException(
        code: ApiResponseCodes.invalidParameterType,
        message: 'Máy chủ không trả về URL tải phần video.',
      );
    }
    return url;
  }

  Future<void> uploadPart({
    required String uploadUrl,
    required Stream<List<int>> bytes,
    required int contentLength,
    required String contentType,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
  }) async {
    try {
      await _uploadClient.put<void>(
        uploadUrl,
        data: bytes,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        options: Options(
          contentType: contentType,
          responseType: ResponseType.plain,
          sendTimeout: AppConstants.lecturePartUploadTimeout,
          receiveTimeout: AppConstants.lecturePartUploadTimeout,
          headers: <String, dynamic>{
            Headers.contentLengthHeader: contentLength,
          },
        ),
      );
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) rethrow;
      throw ApiException(
        code: ApiResponseCodes.fileUploadFailed,
        message: 'Không thể tải một phần video lên kho lưu trữ.',
        httpStatus: error.response?.statusCode,
      );
    }
  }

  Future<PostMedia> complete(String uploadId) async {
    final response = await _apiClient.post(
      ApiPaths.completeLectureVideoUpload(uploadId),
    );
    final media = PostMedia.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
    if (media.url.isEmpty || !media.isVideo) {
      throw const ApiException(
        code: ApiResponseCodes.invalidParameterType,
        message: 'Máy chủ chưa xác minh được video đã tải lên.',
      );
    }
    return media;
  }

  Future<void> cancel(String uploadId) {
    return _apiClient.deleteNoContent(
      ApiPaths.lectureVideoUpload(uploadId),
    );
  }
}
