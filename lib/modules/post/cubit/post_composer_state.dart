import 'package:equatable/equatable.dart';

import '../model/post_models.dart';

enum PostComposerStatus {
  initial,
  loading,
  ready,
  submitting,
  success,
  failure
}

class PostComposerState extends Equatable {
  const PostComposerState({
    this.status = PostComposerStatus.initial,
    this.localImages = const <LocalPostImage>[],
    this.existingMedia = const <PostMedia>[],
    this.post,
    this.message,
  });

  final PostComposerStatus status;
  final List<LocalPostImage> localImages;
  final List<PostMedia> existingMedia;
  final SocialPost? post;
  final String? message;

  int get imageCount => localImages.length + existingMedia.length;

  PostComposerState copyWith({
    PostComposerStatus? status,
    List<LocalPostImage>? localImages,
    List<PostMedia>? existingMedia,
    SocialPost? post,
    String? message,
    bool clearMessage = false,
  }) {
    return PostComposerState(
      status: status ?? this.status,
      localImages: localImages ?? this.localImages,
      existingMedia: existingMedia ?? this.existingMedia,
      post: post ?? this.post,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[status, localImages, existingMedia, post, message];
}
