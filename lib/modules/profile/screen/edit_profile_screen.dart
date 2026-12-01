import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/app_toast.dart';
import '../cubit/profile_cubit.dart';
import '../cubit/profile_state.dart';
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
  final TextEditingController _avatarUrlController = TextEditingController();
  final TextEditingController _coverUrlController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  bool _initialized = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _avatarUrlController.dispose();
    _coverUrlController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _initialize(UserProfile profile) {
    if (_initialized) {
      return;
    }
    _initialized = true;
    _fullNameController.text = profile.fullName;
    _avatarUrlController.text = profile.avatarUrl ?? '';
    _coverUrlController.text = profile.coverUrl ?? '';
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
            avatarUrl: _avatarUrlController.text.trim(),
            coverUrl: _coverUrlController.text.trim(),
            bio: _bioController.text.trim(),
          ),
        );
  }

  String? _validateUrl(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return null;
    }
    final uri = Uri.tryParse(text);
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return 'URL phải bắt đầu bằng http:// hoặc https://.';
    }
    return null;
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
                        TextFormField(
                          controller: _avatarUrlController,
                          enabled: !isSaving,
                          validator: _validateUrl,
                          decoration: const InputDecoration(
                            labelText: 'URL ảnh đại diện',
                            prefixIcon: Icon(Icons.account_circle_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _coverUrlController,
                          enabled: !isSaving,
                          validator: _validateUrl,
                          decoration: const InputDecoration(
                            labelText: 'URL ảnh bìa',
                            prefixIcon: Icon(Icons.image_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _bioController,
                          enabled: !isSaving,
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
                          onPressed: isSaving ? null : _submit,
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
