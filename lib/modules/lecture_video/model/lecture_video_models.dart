import 'package:equatable/equatable.dart';

import '../../post/model/post_models.dart';

class LectureVideoSubject extends Equatable {
  const LectureVideoSubject({
    required this.id,
    required this.code,
    required this.name,
  });

  final int id;
  final String code;
  final String name;

  String get label => code.isEmpty ? name : '$code · $name';

  @override
  List<Object> get props => <Object>[id, code, name];
}

class LectureVideoUploadSession extends Equatable {
  const LectureVideoUploadSession({
    required this.id,
    required this.partSize,
    required this.uploadedParts,
    this.media,
  });

  final String id;
  final int partSize;
  final Set<int> uploadedParts;
  final PostMedia? media;

  factory LectureVideoUploadSession.fromJson(Map<String, dynamic> json) {
    final rawParts = json['uploaded_parts'];
    final rawMedia = json['media'];
    return LectureVideoUploadSession(
      id: json['id']?.toString() ?? '',
      partSize: _asInt(json['part_size']),
      uploadedParts: rawParts is List
          ? rawParts.map(_asInt).where((part) => part > 0).toSet()
          : <int>{},
      media: rawMedia is Map
          ? PostMedia.fromJson(Map<String, dynamic>.from(rawMedia))
          : null,
    );
  }

  int totalParts(int fileSize) {
    if (fileSize <= 0 || partSize <= 0) return 0;
    return (fileSize + partSize - 1) ~/ partSize;
  }

  @override
  List<Object?> get props => <Object?>[id, partSize, uploadedParts, media];
}

int _asInt(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
