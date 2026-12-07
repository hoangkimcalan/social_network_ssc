import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/error_response.dart';
import '../../../core/utilities/content_validator.dart';
import '../../academic_management/repository/academic_repository.dart';
import '../../post/model/post_models.dart';
import '../../post/repository/post_repository.dart';
import '../model/lecture_video_models.dart';
import '../repository/lecture_video_repository.dart';
import 'lecture_video_state.dart';

class LectureVideoCubit extends Cubit<LectureVideoState> {
  LectureVideoCubit({
    required LectureVideoRepository repository,
    required PostRepository postRepository,
    required AcademicRepository academicRepository,
    required bool isAdmin,
    String Function()? createUploadId,
  })  : _repository = repository,
        _postRepository = postRepository,
        _academicRepository = academicRepository,
        _isAdmin = isAdmin,
        _createUploadId = createUploadId ?? const Uuid().v4,
        super(const LectureVideoState());

  final LectureVideoRepository _repository;
  final PostRepository _postRepository;
  final AcademicRepository _academicRepository;
  final bool _isAdmin;
  final String Function() _createUploadId;

  XFile? _selectedFile;
  String? _uploadId;
  CancelToken? _partCancelToken;
  bool _cancelRequested = false;

  Future<void> loadSubjects() async {
    emit(
        state.copyWith(status: LectureVideoStatus.loading, clearMessage: true));
    try {
      final subjects = <LectureVideoSubject>[];
      if (_isAdmin) {
        final catalog = await _academicRepository.getSubjects();
        subjects.addAll(catalog.map((item) => LectureVideoSubject(
              id: item.id,
              code: item.code,
              name: item.name,
            )));
      } else {
        final classes = await _academicRepository.getMyCourseClasses();
        final seen = <int>{};
        for (final courseClass in classes) {
          if (courseClass.subjectId > 0 && seen.add(courseClass.subjectId)) {
            subjects.add(LectureVideoSubject(
              id: courseClass.subjectId,
              code: courseClass.subjectCode,
              name: courseClass.subjectName,
            ));
          }
        }
      }
      emit(state.copyWith(
        status: LectureVideoStatus.ready,
        subjects: subjects,
        selectedSubjectId: subjects.length == 1 ? subjects.first.id : null,
        clearSelectedSubject: subjects.length != 1,
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        status: LectureVideoStatus.failure,
        message: error.message,
      ));
    } on Object {
      emit(state.copyWith(
        status: LectureVideoStatus.failure,
        message: 'Không thể tải danh sách môn học.',
      ));
    }
  }

  void selectSubject(int? subjectId) {
    emit(state.copyWith(
      status: LectureVideoStatus.ready,
      selectedSubjectId: subjectId,
      clearSelectedSubject: subjectId == null,
      clearMessage: true,
    ));
  }

  Future<String?> selectVideo(XFile file) async {
    final contentType = _contentTypeFor(file.name);
    if (contentType == null) {
      return 'Chỉ hỗ trợ video MP4 hoặc WebM.';
    }
    try {
      final size = await file.length();
      if (size <= 0) return 'Tệp video không có dữ liệu.';
      if (size > AppConstants.maxLectureVideoBytes) {
        return 'Video không được vượt quá 2 GiB.';
      }
      _partCancelToken?.cancel();
      _selectedFile = file;
      _uploadId = null;
      emit(state.copyWith(
        status: LectureVideoStatus.ready,
        fileName: file.name,
        fileSize: size,
        contentType: contentType,
        clearUploadId: true,
        uploadedParts: const <int>{},
        totalParts: 0,
        progress: 0,
        clearMessage: true,
      ));
      return null;
    } on Object {
      return 'Không thể đọc tệp video đã chọn.';
    }
  }

  Future<void> uploadAndPublish(String content) async {
    if (state.isBusy) return;
    final file = _selectedFile;
    final subjectId = state.selectedSubjectId;
    if (file == null || !state.hasFile) {
      _fail('Vui lòng chọn video MP4 hoặc WebM.');
      return;
    }
    if (subjectId == null || subjectId <= 0) {
      _fail('Vui lòng chọn môn học của bài giảng.');
      return;
    }
    final textError = ContentValidator.text(
      value: content,
      maxWords: 500,
      label: 'Nội dung bài giảng',
      allowEmpty: true,
    );
    if (textError != null) {
      _fail(textError);
      return;
    }

    _cancelRequested = false;
    _uploadId ??= _createUploadId();
    final uploadId = _uploadId!;
    emit(state.copyWith(
      status: LectureVideoStatus.uploading,
      uploadId: uploadId,
      clearMessage: true,
    ));

    try {
      final session = await _repository.start(
        uploadId: uploadId,
        fileName: state.fileName!,
        contentType: state.contentType!,
        fileSize: state.fileSize,
      );
      if (_cancelRequested) return;
      PostMedia media;
      if (session.media != null) {
        media = session.media!;
        emit(state.copyWith(progress: 1));
      } else {
        if (session.partSize <= 0) {
          throw const FormatException('Kích thước phần video không hợp lệ.');
        }
        final totalParts = session.totalParts(state.fileSize);
        final uploadedParts = <int>{...session.uploadedParts};
        emit(state.copyWith(
          totalParts: totalParts,
          uploadedParts: uploadedParts,
          progress: _completedBytes(
                uploadedParts,
                session.partSize,
                state.fileSize,
              ) /
              state.fileSize,
        ));

        for (var part = 1; part <= totalParts; part++) {
          if (_cancelRequested) return;
          if (uploadedParts.contains(part)) continue;
          final start = (part - 1) * session.partSize;
          final end = math.min(start + session.partSize, state.fileSize);
          final partLength = end - start;
          final uploadUrl = await _repository.requestPartUrl(
            uploadId: uploadId,
            partNumber: part,
          );
          _partCancelToken = CancelToken();
          final bytesBeforePart = _completedBytes(
            uploadedParts,
            session.partSize,
            state.fileSize,
          );
          await _repository.uploadPart(
            uploadUrl: uploadUrl,
            bytes: file.openRead(start, end),
            contentLength: partLength,
            contentType: state.contentType!,
            cancelToken: _partCancelToken,
            onSendProgress: (sent, _) {
              if (isClosed || _cancelRequested) return;
              emit(state.copyWith(
                progress:
                    ((bytesBeforePart + sent) / state.fileSize).clamp(0.0, 1.0),
              ));
            },
          );
          uploadedParts.add(part);
          emit(state.copyWith(
            uploadedParts: <int>{...uploadedParts},
            progress: _completedBytes(
                  uploadedParts,
                  session.partSize,
                  state.fileSize,
                ) /
                state.fileSize,
          ));
        }
        media = await _repository.complete(uploadId);
      }
      if (_cancelRequested) return;
      final post = await _postRepository.createLearningVideoPost(
        content: content,
        media: media,
        subjectId: subjectId,
      );
      emit(state.copyWith(
        status: LectureVideoStatus.success,
        progress: 1,
        post: post,
        message: 'Đã đăng video bài giảng.',
      ));
    } on DioException catch (error) {
      if (CancelToken.isCancel(error) || _cancelRequested) return;
      _fail('Không thể tải video lên kho lưu trữ. Vui lòng thử lại.');
    } on ApiException catch (error) {
      if (_cancelRequested) return;
      _fail(error.message);
    } on Object {
      if (_cancelRequested) return;
      _fail('Không thể hoàn tất video bài giảng. Vui lòng thử lại.');
    } finally {
      _partCancelToken = null;
    }
  }

  Future<void> cancelUpload() async {
    if (!state.isBusy || state.status == LectureVideoStatus.cancelling) return;
    _cancelRequested = true;
    _partCancelToken?.cancel('Người dùng hủy tải video.');
    final uploadId = _uploadId;
    emit(state.copyWith(status: LectureVideoStatus.cancelling));
    try {
      if (uploadId != null) await _repository.cancel(uploadId);
      _uploadId = null;
      emit(state.copyWith(
        status: LectureVideoStatus.ready,
        clearUploadId: true,
        uploadedParts: const <int>{},
        totalParts: 0,
        progress: 0,
        message: 'Đã hủy phiên tải video.',
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        status: LectureVideoStatus.failure,
        message: error.message,
      ));
    } on Object {
      emit(state.copyWith(
        status: LectureVideoStatus.failure,
        message: 'Không thể hủy phiên tải video.',
      ));
    }
  }

  void consumeMessage() => emit(state.copyWith(clearMessage: true));

  int _completedBytes(Set<int> parts, int partSize, int fileSize) {
    var total = 0;
    for (final part in parts) {
      final start = (part - 1) * partSize;
      if (start >= fileSize) continue;
      total += math.min(partSize, fileSize - start);
    }
    return math.min(total, fileSize);
  }

  String? _contentTypeFor(String fileName) {
    final normalized = fileName.toLowerCase();
    if (normalized.endsWith('.mp4')) return 'video/mp4';
    if (normalized.endsWith('.webm')) return 'video/webm';
    return null;
  }

  void _fail(String message) {
    emit(state.copyWith(
      status: LectureVideoStatus.failure,
      message: message,
    ));
  }

  @override
  Future<void> close() {
    _partCancelToken?.cancel('Màn hình tải video đã đóng.');
    return super.close();
  }
}
