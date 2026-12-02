import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../../../core/utilities/content_validator.dart';
import '../model/post_models.dart';
import '../repository/post_repository.dart';
import 'post_composer_state.dart';

class PostComposerCubit extends Cubit<PostComposerState> {
  PostComposerCubit(this._repository) : super(const PostComposerState());

  final PostRepository _repository;

  Future<void> loadForEdit(int postId) async {
    emit(state.copyWith(status: PostComposerStatus.loading));
    try {
      final post = await _repository.getPost(postId);
      emit(PostComposerState(
        status: PostComposerStatus.ready,
        post: post,
        existingMedia: post.media,
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        status: PostComposerStatus.failure,
        message: error.message,
      ));
    } on Object {
      emit(state.copyWith(
        status: PostComposerStatus.failure,
        message: 'Không thể tải bài viết.',
      ));
    }
  }

  String? addImage(Uint8List bytes, String fileName) {
    if (state.imageCount >= 4) {
      return 'Mỗi bài viết chỉ được đăng tối đa 4 ảnh.';
    }
    final error = ContentValidator.image(bytes, fileName);
    if (error != null) return error;
    emit(state.copyWith(
      status: PostComposerStatus.ready,
      localImages: <LocalPostImage>[
        ...state.localImages,
        LocalPostImage(bytes: bytes, fileName: fileName),
      ],
      clearMessage: true,
    ));
    return null;
  }

  void removeLocalImage(int index) {
    final images = List<LocalPostImage>.of(state.localImages)..removeAt(index);
    emit(state.copyWith(localImages: images));
  }

  void removeExistingImage(int index) {
    final images = List<PostMedia>.of(state.existingMedia)..removeAt(index);
    emit(state.copyWith(existingMedia: images));
  }

  Future<void> submit({required String content, int? postId}) async {
    if (state.status == PostComposerStatus.submitting) return;
    final textError = ContentValidator.text(
      value: content,
      maxWords: 500,
      label: 'Bài viết',
      allowEmpty: state.imageCount > 0,
    );
    if (textError != null) {
      emit(state.copyWith(
          status: PostComposerStatus.failure, message: textError));
      return;
    }
    emit(state.copyWith(
      status: PostComposerStatus.submitting,
      clearMessage: true,
    ));
    try {
      final uploaded = <PostMedia>[];
      for (final image in state.localImages) {
        uploaded.add(await _repository.uploadPostImage(
          bytes: image.bytes,
          fileName: image.fileName,
        ));
      }
      final media = <PostMedia>[...state.existingMedia, ...uploaded];
      final post = postId == null
          ? await _repository.createPost(content: content, media: media)
          : await _repository.updatePost(
              postId: postId,
              content: content,
              media: media,
            );
      emit(state.copyWith(
        status: PostComposerStatus.success,
        post: post,
        existingMedia: media,
        localImages: const <LocalPostImage>[],
        message: postId == null ? 'Đã đăng bài viết.' : 'Đã cập nhật bài viết.',
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        status: PostComposerStatus.failure,
        message: error.message,
      ));
    } on Object {
      emit(state.copyWith(
        status: PostComposerStatus.failure,
        message: 'Không thể lưu bài viết. Vui lòng thử lại.',
      ));
    }
  }

  void consumeMessage() => emit(state.copyWith(clearMessage: true));
}
