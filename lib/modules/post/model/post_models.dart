import 'dart:typed_data';

import 'package:equatable/equatable.dart';

int _asInt(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

String? _asNullableString(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

DateTime? _asDateTime(Object? value) =>
    DateTime.tryParse(value?.toString() ?? '');

class PostAuthor extends Equatable {
  const PostAuthor({
    required this.userId,
    required this.fullName,
    required this.role,
    this.avatarUrl,
    this.frameUrl,
  });

  final int userId;
  final String fullName;
  final String role;
  final String? avatarUrl;
  final String? frameUrl;

  bool get hasUserProfile => userId > 0;

  factory PostAuthor.fromJson(Map<String, dynamic> json) => PostAuthor(
        userId: _asInt(json['user_id'] ?? json['id']),
        fullName: json['full_name']?.toString() ?? 'Người dùng',
        role: json['role']?.toString() ?? '',
        avatarUrl: _asNullableString(json['avatar_url']),
        frameUrl: _asNullableString(json['frame_url']),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'user_id': userId,
        'full_name': fullName,
        'role': role,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
        if (frameUrl != null) 'frame_url': frameUrl,
      };

  @override
  List<Object?> get props => <Object?>[
        userId,
        fullName,
        role,
        avatarUrl,
        frameUrl,
      ];
}

class PostMedia extends Equatable {
  const PostMedia({
    required this.url,
    this.objectKey,
    this.type = 'IMAGE',
    this.width,
    this.height,
    this.size,
    this.duration,
    this.name,
    this.thumbnailUrl,
  });

  final String url;
  final String? objectKey;
  final String type;
  final int? width;
  final int? height;
  final int? size;
  final int? duration;
  final String? name;
  final String? thumbnailUrl;

  bool get isVideo => type.toUpperCase() == 'VIDEO';

  factory PostMedia.fromJson(Object? value) {
    if (value is String) return PostMedia(url: value);
    final json = value is Map
        ? Map<String, dynamic>.from(value)
        : const <String, dynamic>{};
    return PostMedia(
      url: json['url']?.toString() ?? json['media_url']?.toString() ?? '',
      objectKey: _asNullableString(json['key'] ?? json['object_key']),
      type:
          json['type']?.toString() ?? json['media_type']?.toString() ?? 'IMAGE',
      width: json['width'] == null ? null : _asInt(json['width']),
      height: json['height'] == null ? null : _asInt(json['height']),
      size: json['size'] == null
          ? (json['file_size'] == null ? null : _asInt(json['file_size']))
          : _asInt(json['size']),
      duration: json['duration'] == null ? null : _asInt(json['duration']),
      name: _asNullableString(json['name']),
      thumbnailUrl: _asNullableString(json['thumbnail_url']),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (objectKey != null) 'key': objectKey,
        'url': url,
        'type': type,
        if (width != null) 'width': width,
        if (height != null) 'height': height,
        if (size != null) 'size': size,
        if (duration != null) 'duration': duration,
        if (name != null) 'name': name,
        if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
      };

  @override
  List<Object?> get props => <Object?>[
        url,
        objectKey,
        type,
        width,
        height,
        size,
        duration,
        name,
        thumbnailUrl,
      ];
}

class SocialPost extends Equatable {
  const SocialPost({
    required this.postId,
    required this.content,
    required this.author,
    required this.media,
    required this.reactCount,
    required this.commentCount,
    required this.reactedByMe,
    required this.createdAt,
    this.updatedAt,
  });

  final int postId;
  final String content;
  final PostAuthor author;
  final List<PostMedia> media;
  final int reactCount;
  final int commentCount;
  final bool reactedByMe;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory SocialPost.fromJson(Map<String, dynamic> json) {
    final authorValue = json['author'];
    final mediaValue = json['media_urls'];
    return SocialPost(
      postId: _asInt(json['post_id'] ?? json['id']),
      content: json['content']?.toString() ?? '',
      author: PostAuthor.fromJson(
        authorValue is Map
            ? Map<String, dynamic>.from(authorValue)
            : const <String, dynamic>{},
      ),
      media: mediaValue is List
          ? mediaValue
              .map(PostMedia.fromJson)
              .where((item) => item.url.isNotEmpty)
              .toList(growable: false)
          : const <PostMedia>[],
      reactCount: _asInt(json['react_count']),
      commentCount: _asInt(json['comment_count']),
      reactedByMe: json['reacted_by_me'] == true ||
          json['my_reaction']?.toString() == 'LIKE',
      createdAt: _asDateTime(json['created_at']),
      updatedAt: _asDateTime(json['updated_at']),
    );
  }

  factory SocialPost.fromFeedJson(Map<String, dynamic> json) {
    final rawContent = json['content'];
    final content = rawContent is Map
        ? Map<String, dynamic>.from(rawContent)
        : const <String, dynamic>{};
    final merged = <String, dynamic>{
      ...content,
      'post_id': json['target_id'],
      'content': content['content'] ??
          content['description'] ??
          content['title'] ??
          '',
      'author': json['actor'],
      'created_at': json['created_at'],
    };
    return SocialPost.fromJson(merged);
  }

  SocialPost copyWith({
    int? reactCount,
    int? commentCount,
    bool? reactedByMe,
  }) {
    return SocialPost(
      postId: postId,
      content: content,
      author: author,
      media: media,
      reactCount: reactCount ?? this.reactCount,
      commentCount: commentCount ?? this.commentCount,
      reactedByMe: reactedByMe ?? this.reactedByMe,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toCacheJson() => <String, dynamic>{
        'post_id': postId,
        'content': content,
        'author': author.toJson(),
        'media_urls': media.map((item) => item.toJson()).toList(),
        'react_count': reactCount,
        'comment_count': commentCount,
        'reacted_by_me': reactedByMe,
        if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
        if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
      };

  @override
  List<Object?> get props => <Object?>[
        postId,
        content,
        author,
        media,
        reactCount,
        commentCount,
        reactedByMe,
        createdAt,
        updatedAt,
      ];
}

class PostComment extends Equatable {
  const PostComment({
    required this.commentId,
    required this.targetId,
    required this.content,
    required this.author,
    required this.createdAt,
    required this.deleted,
    required this.replyCount,
    required this.replies,
    this.parentCommentId,
  });

  final int commentId;
  final int targetId;
  final int? parentCommentId;
  final String content;
  final PostAuthor author;
  final DateTime? createdAt;
  final bool deleted;
  final int replyCount;
  final List<PostComment> replies;

  factory PostComment.fromJson(Map<String, dynamic> json) {
    final authorValue = json['author'];
    final repliesValue = json['replies'];
    return PostComment(
      commentId: _asInt(json['comment_id']),
      targetId: _asInt(json['target_id']),
      parentCommentId: json['parent_comment_id'] == null
          ? null
          : _asInt(json['parent_comment_id']),
      content: json['content']?.toString() ?? '',
      author: PostAuthor.fromJson(
        authorValue is Map
            ? Map<String, dynamic>.from(authorValue)
            : const <String, dynamic>{},
      ),
      createdAt: _asDateTime(json['created_at']),
      deleted: json['deleted'] == true,
      replyCount: _asInt(json['reply_count']),
      replies: repliesValue is List
          ? repliesValue
              .whereType<Map>()
              .map((item) => PostComment.fromJson(
                    Map<String, dynamic>.from(item),
                  ))
              .toList(growable: false)
          : const <PostComment>[],
    );
  }

  @override
  List<Object?> get props => <Object?>[
        commentId,
        targetId,
        parentCommentId,
        content,
        author,
        createdAt,
        deleted,
        replyCount,
        replies,
      ];
}

class CursorPage<T> {
  const CursorPage({
    required this.items,
    required this.after,
    required this.hasNext,
  });

  final List<T> items;
  final String? after;
  final bool hasNext;
}

class LocalPostImage extends Equatable {
  const LocalPostImage({required this.bytes, required this.fileName});

  final Uint8List bytes;
  final String fileName;

  @override
  List<Object> get props => <Object>[bytes, fileName];
}
