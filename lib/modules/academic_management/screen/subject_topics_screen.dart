import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/app_toast.dart';
import '../cubit/course_class_state.dart';
import '../cubit/subject_catalog_cubit.dart';
import '../cubit/subject_catalog_state.dart';
import '../model/academic_models.dart';

class SubjectTopicsScreen extends StatelessWidget {
  const SubjectTopicsScreen({
    required this.subjectId,
    required this.canManage,
    this.subject,
    super.key,
  });

  final int subjectId;
  final bool canManage;
  final SubjectCatalogItem? subject;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SubjectCatalogCubit, SubjectCatalogState>(
      listenWhen: (previous, current) =>
          previous.actionStatus != current.actionStatus,
      listener: (context, state) {
        if (state.actionStatus == AcademicActionStatus.failure) {
          AppSnackbar.showError(
            context,
            state.message ?? 'Không thể cập nhật chủ đề.',
          );
          context.read<SubjectCatalogCubit>().consumeAction();
        } else if (state.actionStatus == AcademicActionStatus.success) {
          AppToast.showSuccess(
            context,
            state.message ?? 'Đã cập nhật chủ đề.',
          );
          context.read<SubjectCatalogCubit>().consumeAction();
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              subject == null ? 'Chủ đề môn học' : '${subject!.code} · Chủ đề',
            ),
          ),
          floatingActionButton: canManage
              ? FloatingActionButton.extended(
                  onPressed: () => _openTopicForm(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Tạo chủ đề'),
                )
              : null,
          body: _buildBody(context, state),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, SubjectCatalogState state) {
    switch (state.topicStatus) {
      case AcademicLoadStatus.initial:
      case AcademicLoadStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case AcademicLoadStatus.empty:
        return const Center(child: Text('Môn học chưa có chủ đề nào.'));
      case AcademicLoadStatus.failure:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.cloud_off_outlined,
                  size: 56,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: 12),
                Text(
                  state.message ?? 'Không thể tải danh sách chủ đề.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => context
                      .read<SubjectCatalogCubit>()
                      .loadTopics(subjectId, canManage: canManage),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        );
      case AcademicLoadStatus.success:
        return RefreshIndicator(
          onRefresh: () => context
              .read<SubjectCatalogCubit>()
              .loadTopics(subjectId, canManage: canManage),
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, 16, 16, canManage ? 96 : 16),
            itemCount: state.topics.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final topic = state.topics[index];
              return Card(
                child: ListTile(
                  leading: Icon(
                    topic.active
                        ? Icons.check_circle_outline_rounded
                        : Icons.pause_circle_outline_rounded,
                    color: topic.active
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  title: Text(topic.name),
                  subtitle: Text(
                    topic.active ? 'Đang sử dụng' : 'Đã tạm ngừng',
                  ),
                  trailing: canManage ? const Icon(Icons.edit_outlined) : null,
                  onTap: canManage && topic is ManagedSubjectTopic
                      ? () => _openTopicForm(context, topic: topic)
                      : null,
                ),
              );
            },
          ),
        );
    }
  }

  Future<void> _openTopicForm(
    BuildContext context, {
    ManagedSubjectTopic? topic,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => BlocProvider<SubjectCatalogCubit>.value(
        value: context.read<SubjectCatalogCubit>(),
        child: _TopicFormSheet(
          subjectId: subjectId,
          topic: topic,
        ),
      ),
    );
  }
}

class _TopicFormSheet extends StatefulWidget {
  const _TopicFormSheet({required this.subjectId, this.topic});

  final int subjectId;
  final ManagedSubjectTopic? topic;

  @override
  State<_TopicFormSheet> createState() => _TopicFormSheetState();
}

class _TopicFormSheetState extends State<_TopicFormSheet> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.topic?.name,
  );
  late bool _active = widget.topic?.active ?? true;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty || name.length > 100) {
      return;
    }
    final cubit = context.read<SubjectCatalogCubit>();
    final topic = widget.topic;
    if (topic == null) {
      cubit.createTopic(
        widget.subjectId,
        CreateTopicRequest(name: name, active: _active),
      );
    } else {
      cubit.updateTopic(
        widget.subjectId,
        topic.id,
        UpdateTopicRequest(
          name: name,
          active: _active,
          version: topic.version,
        ),
      );
    }
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            widget.topic == null ? 'Tạo chủ đề' : 'Cập nhật chủ đề',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            autofocus: true,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Tên chủ đề'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Đang sử dụng'),
            value: _active,
            onChanged: (value) => setState(() => _active = value),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _submit,
            child: Text(widget.topic == null ? 'Tạo chủ đề' : 'Lưu thay đổi'),
          ),
        ],
      ),
    );
  }
}
