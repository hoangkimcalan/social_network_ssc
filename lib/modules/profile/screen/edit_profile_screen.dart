import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/app_toast.dart';
import '../cubit/profile_cubit.dart';
import '../cubit/profile_state.dart';
import '../model/profile_media_upload.dart';
import '../model/update_profile_request.dart';
import '../model/user_profile.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  String? _avatarUrl;
  String? _coverUrl;
  bool _initialized = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _initialize(UserProfile profile) {
    if (_initialized) {
      return;
    }
    _initialized = true;
    _fullNameController.text = profile.fullName;
    _avatarUrl = profile.avatarUrl;
    _coverUrl = profile.coverUrl;
    _bioController.text = profile.bio ?? '';
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState?.validate() != true) {
      return;
    }
    context.read<ProfileCubit>().updateCurrentUser(
          UpdateProfileRequest(
            fullName: _fullNameController.text.trim(),
            avatarUrl: _avatarUrl,
            coverUrl: _coverUrl,
            bio: _bioController.text.trim(),
          ),
        );
  }

  Future<void> _pickAndUpload(
    ImageSource source,
    ProfileMediaPurpose purpose,
  ) async {
    try {
      final image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 88,
        maxWidth: 2048,
        maxHeight: 2048,
        requestFullMetadata: false,
      );
      if (image == null || !mounted) {
        return;
      }
      final bytes = await image.readAsBytes();
      if (!mounted) {
        return;
      }
      await context.read<ProfileCubit>().uploadProfileImage(
            bytes: bytes,
            fileName: image.name,
            purpose: purpose,
          );
    } on Object {
      if (mounted) {
        AppSnackbar.showError(
          context,
          'Không thể đọc ảnh đã chọn. Vui lòng thử lại.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileCubit, ProfileState>(
      listenWhen: (previous, current) =>
          previous.actionStatus != current.actionStatus ||
          previous.message != current.message,
      listener: (context, state) {
        final message = state.message;
        if (message == null) {
          return;
        }
        if ((state.action == ProfileAction.uploadAvatar ||
                state.action == ProfileAction.uploadCover) &&
            state.actionStatus == ProfileActionStatus.success &&
            state.uploadedMediaUrl != null) {
          setState(() {
            if (state.action == ProfileAction.uploadAvatar) {
              _avatarUrl = state.uploadedMediaUrl;
            } else {
              _coverUrl = state.uploadedMediaUrl;
            }
          });
          AppToast.showSuccess(context, message);
          context.read<ProfileCubit>().consumeAction();
          return;
        }
        if (state.action == ProfileAction.update &&
            state.actionStatus == ProfileActionStatus.success) {
          AppToast.showSuccess(context, message);
          context.read<ProfileCubit>().consumeAction();
          context.pop();
        } else if (state.actionStatus == ProfileActionStatus.failure) {
          AppSnackbar.showError(context, message);
          context.read<ProfileCubit>().consumeAction();
        }
      },
      builder: (context, state) {
        final profile = state.profile;
        if (profile != null) {
          _initialize(profile);
        }
        final isSaving = state.action == ProfileAction.update &&
            state.actionStatus == ProfileActionStatus.loading;
        final isUploading = (state.action == ProfileAction.uploadAvatar ||
                state.action == ProfileAction.uploadCover) &&
            state.actionStatus == ProfileActionStatus.loading;
        final isBusy = isSaving || isUploading;

        return Scaffold(
          appBar: AppBar(title: const Text('Chỉnh sửa hồ sơ')),
          body: switch (state.status) {
            ProfileStatus.initial ||
            ProfileStatus.loading =>
              const Center(child: CircularProgressIndicator()),
            ProfileStatus.failure => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    state.message ?? 'Không thể tải hồ sơ.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ProfileStatus.empty =>
              const Center(child: Text('Không có thông tin hồ sơ.')),
            ProfileStatus.success => SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        TextFormField(
                          controller: _fullNameController,
                          enabled: !isSaving,
                          maxLength: 100,
                          validator: (value) => value?.trim().isEmpty == true
                              ? 'Vui lòng nhập họ tên.'
                              : null,
                          decoration: const InputDecoration(
                            labelText: 'Họ và tên',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _ProfileImageEditor(
                          title: 'Ảnh đại diện',
                          imageUrl: _avatarUrl,
                          isCover: false,
                          enabled: !isBusy,
                          isUploading: isUploading &&
                              state.action == ProfileAction.uploadAvatar,
                          onGallery: () => _pickAndUpload(
                            ImageSource.gallery,
                            ProfileMediaPurpose.avatar,
                          ),
                          onCamera: () => _pickAndUpload(
                            ImageSource.camera,
                            ProfileMediaPurpose.avatar,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _ProfileImageEditor(
                          title: 'Ảnh bìa',
                          imageUrl: _coverUrl,
                          isCover: true,
                          enabled: !isBusy,
                          isUploading: isUploading &&
                              state.action == ProfileAction.uploadCover,
                          onGallery: () => _pickAndUpload(
                            ImageSource.gallery,
                            ProfileMediaPurpose.cover,
                          ),
                          onCamera: () => _pickAndUpload(
                            ImageSource.camera,
                            ProfileMediaPurpose.cover,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _bioController,
                          enabled: !isBusy,
                          maxLength: 500,
                          minLines: 4,
                          maxLines: 8,
                          decoration: const InputDecoration(
                            labelText: 'Giới thiệu',
                            alignLabelWithHint: true,
                            prefixIcon: Icon(Icons.info_outline),
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: isBusy ? null : _submit,
                          child: isSaving
                              ? const SizedBox.square(
                                  dimension: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.white,
                                  ),
                                )
                              : const Text('Lưu thay đổi'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          },
        );
      },
    );
  }
}

class _ProfileImageEditor extends StatelessWidget {
  const _ProfileImageEditor({
    required this.title,
    required this.imageUrl,
    required this.isCover,
    required this.enabled,
    required this.isUploading,
    required this.onGallery,
    required this.onCamera,
  });

  final String title;
  final String? imageUrl;
  final bool isCover;
  final bool enabled;
  final bool isUploading;
  final VoidCallback onGallery;
  final VoidCallback onCamera;

  @override
  Widget build(BuildContext context) {
    final image = imageUrl?.isNotEmpty == true
        ? Image.network(
            imageUrl!,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (context, error, stackTrace) => const Center(
              child: Icon(Icons.broken_image_outlined, size: 40),
            ),
          )
        : const Center(child: Icon(Icons.add_photo_alternate_outlined));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Container(
          height: isCover ? 160 : 128,
          width: isCover ? double.infinity : 128,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.background,
            border: Border.all(color: AppColors.divider),
            borderRadius: BorderRadius.circular(isCover ? 12 : 64),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              image,
              if (isUploading)
                const ColoredBox(
                  color: AppColors.shadow,
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: enabled ? onGallery : null,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Chọn ảnh'),
            ),
            OutlinedButton.icon(
              onPressed: enabled ? onCamera : null,
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Chụp ảnh'),
            ),
          ],
        ),
        const Text(
          'Tối đa 4 MB, không hỗ trợ ảnh động.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}
