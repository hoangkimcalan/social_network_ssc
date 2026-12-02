import 'package:equatable/equatable.dart';

enum ProfileMediaPurpose {
  avatar('AVATAR'),
  cover('COVER');

  const ProfileMediaPurpose(this.apiValue);

  final String apiValue;
}

class ProfileMediaUpload extends Equatable {
  const ProfileMediaUpload({
    required this.url,
    required this.objectKey,
    required this.fileSize,
    required this.contentType,
  });

  final String url;
  final String objectKey;
  final int fileSize;
  final String contentType;

  factory ProfileMediaUpload.fromJson(Map<String, dynamic> json) {
    return ProfileMediaUpload(
      url: json['url']?.toString() ?? '',
      objectKey: json['object_key']?.toString() ?? '',
      fileSize: _asInt(json['file_size']),
      contentType: json['content_type']?.toString() ?? '',
    );
  }

  @override
  List<Object> get props => <Object>[url, objectKey, fileSize, contentType];
}

int _asInt(Object? value) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
