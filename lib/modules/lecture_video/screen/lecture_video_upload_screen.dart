import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/content_validator.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../cubit/lecture_video_cubit.dart';
import '../cubit/lecture_video_state.dart';
import '../utilities/lecture_video_formatters.dart';

class LectureVideoUploadScreen extends StatefulWidget {
  const LectureVideoUploadScreen({super.key});

  @override
  State<LectureVideoUploadScreen> createState() =>
      _LectureVideoUploadScreenState();
}

class _LectureVideoUploadScreenState extends State<LectureVideoUploadScreen> {
  final TextEditingController _contentController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    final file = await _picker.pickVideo(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    final error = await context.read<LectureVideoCubit>().selectVideo(file);
    if (error != null && mounted) AppSnackbar.showError(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthCubit>().state.session?.role.toUpperCase();
    if (role != 'LECTURER' && role != 'ADMIN') {
      return const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Chỉ giảng viên hoặc quản trị viên được tải video bài giảng.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return BlocConsumer<LectureVideoCubit, LectureVideoState>(
      listenWhen: (previous, current) =>
          previous.status != current.status ||
          previous.message != current.message,
      listener: (context, state) {
        final message = state.message;
        if (state.status == LectureVideoStatus.success) {
          AppSnackbar.showSuccess(
              context, message ?? 'Đã đăng video bài giảng.');
          context.go(AppRoutes.home);
          return;
        }
        if (message == null) return;
        if (state.status == LectureVideoStatus.failure) {
          AppSnackbar.showError(context, message);
        } else {
          AppSnackbar.showSuccess(context, message);
        }
        context.read<LectureVideoCubit>().consumeMessage();
      },
      builder: (context, state) {
        final loading = state.status == LectureVideoStatus.loading;
        return Scaffold(
          appBar: AppBar(title: const Text('Tải video bài giảng')),
          body: loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    const _UploadGuideCard(),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _contentController,
                      enabled: !state.isBusy,
                      minLines: 4,
                      maxLines: 8,
                      maxLength: 4000,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Nội dung bài giảng',
                        hintText: 'Mô tả ngắn nội dung video...',
                        alignLabelWithHint: true,
                        counterText: '',
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${ContentValidator.wordCount(_contentController.text)}/500 từ',
                        style: TextStyle(
                          color: ContentValidator.wordCount(
                                    _contentController.text,
                                  ) >
                                  500
                              ? AppColors.error
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (state.subjects.isEmpty)
                      _NoSubjectCard(
                        failed: state.status == LectureVideoStatus.failure,
                        onRetry: context.read<LectureVideoCubit>().loadSubjects,
                      )
                    else
                      DropdownButtonFormField<int>(
                        value: state.selectedSubjectId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Môn học',
                          prefixIcon: Icon(Icons.menu_book_outlined),
                        ),
                        items: state.subjects
                            .map((subject) => DropdownMenuItem<int>(
                                  value: subject.id,
                                  child: Text(
                                    subject.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(growable: false),
                        onChanged: state.isBusy
                            ? null
                            : context.read<LectureVideoCubit>().selectSubject,
                      ),
                    const SizedBox(height: 16),
                    _VideoSelectionCard(
                      state: state,
                      onPick: state.isBusy ? null : _pickVideo,
                    ),
                    if (state.status == LectureVideoStatus.uploading ||
                        state.status ==
                            LectureVideoStatus.cancelling) ...<Widget>[
                      const SizedBox(height: 16),
                      _UploadProgressCard(state: state),
                    ],
                    const SizedBox(height: 20),
                    if (state.isBusy)
                      OutlinedButton.icon(
                        onPressed: state.status == LectureVideoStatus.cancelling
                            ? null
                            : context.read<LectureVideoCubit>().cancelUpload,
                        icon: state.status == LectureVideoStatus.cancelling
                            ? const SizedBox.square(
                                dimension: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.close_rounded),
                        label: Text(
                          state.status == LectureVideoStatus.cancelling
                              ? 'Đang hủy...'
                              : 'Hủy tải video',
                        ),
                      )
                    else
                      FilledButton.icon(
                        onPressed: state.hasFile && state.subjects.isNotEmpty
                            ? () => context
                                .read<LectureVideoCubit>()
                                .uploadAndPublish(_contentController.text)
                            : null,
                        icon: Icon(
                          state.status == LectureVideoStatus.failure
                              ? Icons.refresh_rounded
                              : Icons.cloud_upload_outlined,
                        ),
                        label: Text(
                          state.status == LectureVideoStatus.failure &&
                                  state.uploadId != null
                              ? 'Tiếp tục tải'
                              : 'Tải lên và đăng bài giảng',
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}

class _UploadGuideCard extends StatelessWidget {
  const _UploadGuideCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.primaryLight,
      child: const Padding(
        padding: EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(Icons.video_library_outlined, color: AppColors.primary),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Hỗ trợ MP4 hoặc WebM, tối đa 2 GiB. Video được tải theo '
                'từng phần và có thể tiếp tục nếu kết nối bị gián đoạn.',
                style: TextStyle(height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoSubjectCard extends StatelessWidget {
  const _NoSubjectCard({required this.failed, required this.onRetry});

  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(
          failed ? Icons.error_outline : Icons.info_outline,
          color: failed ? AppColors.error : AppColors.warning,
        ),
        title: Text(
          failed
              ? 'Không thể tải danh sách môn học'
              : 'Chưa có môn học được phân công',
        ),
        subtitle: Text(
          failed
              ? 'Kiểm tra kết nối rồi thử lại.'
              : 'Giảng viên cần có lớp học phần đang phụ trách trước khi đăng video.',
        ),
        trailing: failed
            ? IconButton(
                tooltip: 'Thử lại',
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
              )
            : null,
      ),
    );
  }
}

class _VideoSelectionCard extends StatelessWidget {
  const _VideoSelectionCard({required this.state, required this.onPick});

  final LectureVideoState state;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: <Widget>[
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.movie_creation_outlined,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: state.hasFile
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          state.fileName!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatFileBytes(state.fileSize),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    )
                  : const Text(
                      'Chưa chọn video',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
            ),
            const SizedBox(width: 8),
            TextButton(onPressed: onPick, child: const Text('Chọn tệp')),
          ],
        ),
      ),
    );
  }
}

class _UploadProgressCard extends StatelessWidget {
  const _UploadProgressCard({required this.state});

  final LectureVideoState state;

  @override
  Widget build(BuildContext context) {
    final percent = (state.progress * 100).clamp(0, 100).round();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Đang tải video',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Text('$percent%'),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(value: state.progress.clamp(0, 1)),
            const SizedBox(height: 8),
            Text(
              state.totalParts > 0
                  ? '${state.uploadedParts.length}/${state.totalParts} phần đã hoàn tất'
                  : 'Đang khởi tạo phiên tải...',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
