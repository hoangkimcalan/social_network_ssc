import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../cubit/report_cubit.dart';
import '../cubit/report_state.dart';
import '../model/report_models.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({
    required this.targetType,
    required this.targetId,
    super.key,
  });

  final ReportTargetType targetType;
  final int targetId;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final TextEditingController _descriptionController = TextEditingController();
  ReportViolationType _violationType = ReportViolationType.spam;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ReportCubit, ReportState>(
      listener: (context, state) {
        if (state.message == null) return;
        if (state.status == ReportStatus.success) {
          AppSnackbar.showSuccess(context, state.message!);
          context.pop(true);
        } else if (state.status == ReportStatus.failure) {
          AppSnackbar.showError(context, state.message!);
        }
      },
      builder: (context, state) {
        final submitting = state.status == ReportStatus.submitting;
        return Scaffold(
          appBar: AppBar(title: const Text('Báo cáo vi phạm')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.privacy_tip_outlined, color: AppColors.primary),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Danh tính người báo cáo được bảo vệ. Chỉ gửi báo cáo cho nội dung thật sự vi phạm.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text('Lý do',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...ReportViolationType.values.map(
                (type) => RadioListTile<ReportViolationType>(
                  contentPadding: EdgeInsets.zero,
                  value: type,
                  groupValue: _violationType,
                  onChanged: submitting
                      ? null
                      : (value) => setState(() => _violationType = value!),
                  title: Text(type.label),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _descriptionController,
                enabled: !submitting,
                minLines: 3,
                maxLines: 5,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Mô tả chi tiết (không bắt buộc)',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              if (state.evidenceName == null)
                OutlinedButton.icon(
                  onPressed: submitting ? null : _pickEvidence,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Thêm một ảnh bằng chứng'),
                )
              else
                ListTile(
                  tileColor: AppColors.background,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: const Icon(Icons.image_outlined),
                  title: Text(
                    state.evidenceName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: const Text('Ảnh riêng tư · tối đa 5 MiB'),
                  trailing: IconButton(
                    onPressed: submitting
                        ? null
                        : context.read<ReportCubit>().removeEvidence,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: submitting ? null : _submit,
                icon: submitting
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.flag_outlined),
                label: const Text('Gửi báo cáo'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickEvidence() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    context.read<ReportCubit>().setEvidence(
          bytes: await file.readAsBytes(),
          fileName: file.name,
        );
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<ReportCubit>().submit(
          targetType: widget.targetType,
          targetId: widget.targetId,
          violationType: _violationType,
          description: _descriptionController.text,
        );
  }
}
