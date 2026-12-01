import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/input_validators.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _oldPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  bool _obscurePasswords = true;

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState?.validate() != true) {
      return;
    }
    context.read<AuthCubit>().changePassword(
          oldPassword: _oldPasswordController.text,
          newPassword: _newPasswordController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          current.action == AuthAction.changePassword &&
          (previous.actionStatus != current.actionStatus ||
              previous.message != current.message),
      listener: (context, state) {
        if (state.actionStatus == AuthActionStatus.failure &&
            state.message != null) {
          AppSnackbar.showError(context, state.message!);
          context.read<AuthCubit>().consumeMessage();
        }
      },
      builder: (context, state) {
        final isLoading = state.action == AuthAction.changePassword &&
            state.actionStatus == AuthActionStatus.loading;
        return Scaffold(
          appBar: AppBar(title: const Text('Đổi mật khẩu')),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Form(
                    key: _formKey,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const Icon(
                          Icons.password_rounded,
                          size: 56,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 24),
                        _PasswordField(
                          controller: _oldPasswordController,
                          label: 'Mật khẩu hiện tại',
                          obscureText: _obscurePasswords,
                          enabled: !isLoading,
                          validator: InputValidators.loginPassword,
                        ),
                        const SizedBox(height: 16),
                        _PasswordField(
                          controller: _newPasswordController,
                          label: 'Mật khẩu mới',
                          obscureText: _obscurePasswords,
                          enabled: !isLoading,
                          validator: (value) {
                            final error = InputValidators.newPassword(value);
                            if (error != null) {
                              return error;
                            }
                            if (value == _oldPasswordController.text) {
                              return 'Mật khẩu mới phải khác mật khẩu hiện tại.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _PasswordField(
                          controller: _confirmPasswordController,
                          label: 'Nhập lại mật khẩu mới',
                          obscureText: _obscurePasswords,
                          enabled: !isLoading,
                          validator: (value) {
                            if (value != _newPasswordController.text) {
                              return 'Mật khẩu nhập lại không khớp.';
                            }
                            return null;
                          },
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: isLoading
                                ? null
                                : () => setState(() {
                                      _obscurePasswords = !_obscurePasswords;
                                    }),
                            icon: Icon(
                              _obscurePasswords
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            label: Text(
                              _obscurePasswords
                                  ? 'Hiện mật khẩu'
                                  : 'Ẩn mật khẩu',
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: isLoading ? null : _submit,
                          child: isLoading
                              ? const SizedBox.square(
                                  dimension: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.white,
                                  ),
                                )
                              : const Text('Đổi mật khẩu'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    required this.obscureText,
    required this.enabled,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final bool obscureText;
  final bool enabled;
  final String? Function(String?) validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      enabled: enabled,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
      ),
    );
  }
}
