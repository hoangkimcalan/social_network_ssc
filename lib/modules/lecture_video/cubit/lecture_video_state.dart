import 'package:equatable/equatable.dart';

import '../../post/model/post_models.dart';
import '../model/lecture_video_models.dart';

enum LectureVideoStatus {
  initial,
  loading,
  ready,
  uploading,
  cancelling,
  success,
  failure,
}

class LectureVideoState extends Equatable {
  const LectureVideoState({
    this.status = LectureVideoStatus.initial,
    this.subjects = const <LectureVideoSubject>[],
    this.selectedSubjectId,
    this.fileName,
    this.fileSize = 0,
    this.contentType,
    this.uploadId,
    this.uploadedParts = const <int>{},
    this.totalParts = 0,
    this.progress = 0,
    this.post,
    this.message,
  });

  final LectureVideoStatus status;
  final List<LectureVideoSubject> subjects;
  final int? selectedSubjectId;
  final String? fileName;
  final int fileSize;
  final String? contentType;
  final String? uploadId;
  final Set<int> uploadedParts;
  final int totalParts;
  final double progress;
  final SocialPost? post;
  final String? message;

  bool get hasFile => fileName?.isNotEmpty == true && fileSize > 0;
  bool get isBusy =>
      status == LectureVideoStatus.uploading ||
      status == LectureVideoStatus.cancelling;

  LectureVideoState copyWith({
    LectureVideoStatus? status,
    List<LectureVideoSubject>? subjects,
    int? selectedSubjectId,
    bool clearSelectedSubject = false,
    String? fileName,
    int? fileSize,
    String? contentType,
    String? uploadId,
    bool clearUploadId = false,
    Set<int>? uploadedParts,
    int? totalParts,
    double? progress,
    SocialPost? post,
    String? message,
    bool clearMessage = false,
  }) {
    return LectureVideoState(
      status: status ?? this.status,
      subjects: subjects ?? this.subjects,
      selectedSubjectId: clearSelectedSubject
          ? null
          : selectedSubjectId ?? this.selectedSubjectId,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      contentType: contentType ?? this.contentType,
      uploadId: clearUploadId ? null : uploadId ?? this.uploadId,
      uploadedParts: uploadedParts ?? this.uploadedParts,
      totalParts: totalParts ?? this.totalParts,
      progress: progress ?? this.progress,
      post: post ?? this.post,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        subjects,
        selectedSubjectId,
        fileName,
        fileSize,
        contentType,
        uploadId,
        uploadedParts,
        totalParts,
        progress,
        post,
        message,
      ];
}
