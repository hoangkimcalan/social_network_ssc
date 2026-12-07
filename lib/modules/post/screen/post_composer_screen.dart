import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/content_validator.dart';
import '../cubit/post_composer_cubit.dart';
import '../cubit/post_composer_state.dart';
import '../model/post_models.dart';

class PostComposerScreen extends StatefulWidget {
  const PostComposerScreen({this.postId, super.key});

  final int? postId;

  @override
  State<PostComposerScreen> createState() => _PostComposerScreenState();
}

class _PostComposerScreenState extends State<PostComposerScreen> {
  final TextEditingController _contentController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  bool _initializedContent = false;

  bool get _isEditing => widget.postId != null;

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickGallery() async {
    final cubit = context.read<PostComposerCubit>();
    final files = await _picker.pickMultiImage();
    for (final file in files) {
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final error = cubit.addImage(bytes, file.name);
      if (error != null && mounted) {
        AppSnackbar.showError(context, error);
        break;
      }
    }
  }

  Future<void> _takePhoto() async {
    final cubit = context.read<PostComposerCubit>();
    final file = await _picker.pickImage(source: ImageSource.camera);
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    final error = cubit.addImage(bytes, file.name);
    if (error != null && mounted) {
      AppSnackbar.showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PostComposerCubit, PostComposerState>(
      listenWhen: (previous, current) =>
          previous.status != current.status ||
          previous.message != current.message,
      listener: (context, state) {
        if (!_initializedContent && state.post != null) {
          _initializedContent = true;
          _contentController.text = state.post!.content;
        }
        if (state.status == PostComposerStatus.success) {
          context.pop(true);
          return;
        }
        if (state.status == PostComposerStatus.failure &&
            state.message != null) {
          AppSnackbar.showError(context, state.message!);
          context.read<PostComposerCubit>().consumeMessage();
        }
      },
      builder: (context, state) {
        final loading = state.status == PostComposerStatus.loading;
        final submitting = state.status == PostComposerStatus.submitting;
        return Scaffold(
          appBar: AppBar(
            title: Text(_isEditing ? 'Chỉnh sửa bài viết' : 'Tạo bài viết'),
            actions: <Widget>[
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton(
                  onPressed: loading || submitting
                      ? null
                      : () => context.read<PostComposerCubit>().submit(
                            content: _contentController.text,
                            postId: widget.postId,
                          ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size(76, 40),
                  ),
                  child: submitting
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEditing ? 'Lưu' : 'Đăng'),
                ),
              ),
            ],
          ),
          body: loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    const Row(
                      children: <Widget>[
                        Icon(Icons.public,
                            size: 18, color: AppColors.textSecondary),
                        SizedBox(width: 6),
                        Text('Công khai',
                            style: TextStyle(color: AppColors.textSecondary)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _contentController,
                      minLines: 6,
                      maxLines: null,
                      maxLength: 4000,
                      autofocus: !_isEditing,
                      decoration: const InputDecoration(
                        hintText: 'Bạn đang nghĩ gì?',
                        border: InputBorder.none,
                        counterText: '',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${ContentValidator.wordCount(_contentController.text)}/500 từ',
                        style: TextStyle(
                          color: ContentValidator.wordCount(
                                      _contentController.text) >
                                  500
                              ? AppColors.error
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SelectedImages(
                      existing: state.existingMedia,
                      local: state.localImages,
                      onRemoveExisting:
                          context.read<PostComposerCubit>().removeExistingImage,
                      onRemoveLocal:
                          context.read<PostComposerCubit>().removeLocalImage,
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Column(
                        children: <Widget>[
                          ListTile(
                            leading: const Icon(Icons.photo_library_outlined,
                                color: AppColors.success),
                            title: const Text('Chọn ảnh từ máy'),
                            subtitle: Text(
                                '${state.imageCount}/4 ảnh · tối đa 4 MB/ảnh'),
                            enabled: state.imageCount < 4 && !submitting,
                            onTap: _pickGallery,
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.camera_alt_outlined,
                                color: AppColors.primary),
                            title: const Text('Chụp ảnh'),
                            enabled: state.imageCount < 4 && !submitting,
                            onTap: _takePhoto,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _SelectedImages extends StatelessWidget {
  const _SelectedImages({
    required this.existing,
    required this.local,
    required this.onRemoveExisting,
    required this.onRemoveLocal,
  });

  final List<PostMedia> existing;
  final List<LocalPostImage> local;
  final ValueChanged<int> onRemoveExisting;
  final ValueChanged<int> onRemoveLocal;

  @override
  Widget build(BuildContext context) {
    if (existing.isEmpty && local.isEmpty) return const SizedBox.shrink();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: existing.length + local.length,
      itemBuilder: (context, index) {
        final isExisting = index < existing.length;
        final existingMedia = isExisting ? existing[index] : null;
        final image = existingMedia?.isVideo == true
            ? ColoredBox(
                color: AppColors.textPrimary,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    if (existingMedia!.thumbnailUrl?.isNotEmpty == true)
                      Image.network(
                        existingMedia.thumbnailUrl!,
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                      ),
                    const Center(
                      child: Icon(
                        Icons.play_circle_fill_rounded,
                        color: AppColors.white,
                        size: 52,
                      ),
                    ),
                  ],
                ),
              )
            : isExisting
                ? Image.network(
                    existing[index].url,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                  )
                : Image.memory(
                    local[index - existing.length].bytes,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                  );
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ClipRRect(borderRadius: BorderRadius.circular(12), child: image),
            Positioned(
              top: 6,
              right: 6,
              child: IconButton.filled(
                tooltip: 'Bỏ ảnh',
                onPressed: () => isExisting
                    ? onRemoveExisting(index)
                    : onRemoveLocal(index - existing.length),
                icon: const Icon(Icons.close, size: 18),
              ),
            ),
          ],
        );
      },
    );
  }
}
