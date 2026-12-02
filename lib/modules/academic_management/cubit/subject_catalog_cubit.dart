import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/academic_models.dart';
import '../repository/academic_repository.dart';
import 'course_class_state.dart';
import 'subject_catalog_state.dart';

class SubjectCatalogCubit extends Cubit<SubjectCatalogState> {
  SubjectCatalogCubit(this._repository) : super(const SubjectCatalogState());

  final AcademicRepository _repository;

  Future<void> loadSubjects() async {
    emit(
      state.copyWith(
        subjectStatus: AcademicLoadStatus.loading,
        subjects: const <SubjectCatalogItem>[],
        clearMessage: true,
      ),
    );
    try {
      final subjects = await _repository.getSubjects();
      emit(
        state.copyWith(
          subjectStatus: subjects.isEmpty
              ? AcademicLoadStatus.empty
              : AcademicLoadStatus.success,
          subjects: subjects,
        ),
      );
    } on ApiException catch (error) {
      _emitSubjectFailure(error.message);
    } on Object {
      _emitSubjectFailure('Không thể tải danh mục môn học.');
    }
  }

  Future<void> loadTopics(int subjectId, {required bool canManage}) async {
    emit(
      state.copyWith(
        topicStatus: AcademicLoadStatus.loading,
        topics: const <SubjectTopic>[],
        managedTopics: const <ManagedSubjectTopic>[],
        clearMessage: true,
      ),
    );
    try {
      if (canManage) {
        final topics = await _repository.getManagedSubjectTopics(subjectId);
        emit(
          state.copyWith(
            topicStatus: topics.isEmpty
                ? AcademicLoadStatus.empty
                : AcademicLoadStatus.success,
            managedTopics: topics,
            topics: topics,
          ),
        );
      } else {
        final topics = await _repository.getSubjectTopics(subjectId);
        emit(
          state.copyWith(
            topicStatus: topics.isEmpty
                ? AcademicLoadStatus.empty
                : AcademicLoadStatus.success,
            topics: topics,
          ),
        );
      }
    } on ApiException catch (error) {
      _emitTopicFailure(error.message);
    } on Object {
      _emitTopicFailure('Không thể tải danh sách chủ đề.');
    }
  }

  Future<void> createTopic(
    int subjectId,
    CreateTopicRequest request,
  ) async {
    if (!_isValidName(request.name)) {
      _emitActionFailure(
        SubjectTopicAction.create,
        'Tên chủ đề phải có từ 1 đến 100 ký tự.',
      );
      return;
    }
    emit(
      state.copyWith(
        action: SubjectTopicAction.create,
        actionStatus: AcademicActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      final created = await _repository.createSubjectTopic(subjectId, request);
      final managedTopics = <ManagedSubjectTopic>[
        ...state.managedTopics,
        created,
      ];
      emit(
        state.copyWith(
          topicStatus: AcademicLoadStatus.success,
          managedTopics: managedTopics,
          topics: managedTopics,
          action: SubjectTopicAction.create,
          actionStatus: AcademicActionStatus.success,
          message: 'Đã tạo chủ đề ${created.name}.',
        ),
      );
    } on ApiException catch (error) {
      _emitActionFailure(SubjectTopicAction.create, error.message);
    } on Object {
      _emitActionFailure(
        SubjectTopicAction.create,
        'Không thể tạo chủ đề.',
      );
    }
  }

  Future<void> updateTopic(
    int subjectId,
    int topicId,
    UpdateTopicRequest request,
  ) async {
    if (!_isValidName(request.name)) {
      _emitActionFailure(
        SubjectTopicAction.update,
        'Tên chủ đề phải có từ 1 đến 100 ký tự.',
      );
      return;
    }
    emit(
      state.copyWith(
        action: SubjectTopicAction.update,
        actionStatus: AcademicActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      final updated = await _repository.updateSubjectTopic(
        subjectId,
        topicId,
        request,
      );
      final managedTopics = state.managedTopics
          .map((topic) => topic.id == updated.id ? updated : topic)
          .toList(growable: false);
      emit(
        state.copyWith(
          managedTopics: managedTopics,
          topics: managedTopics,
          action: SubjectTopicAction.update,
          actionStatus: AcademicActionStatus.success,
          message: 'Đã cập nhật chủ đề ${updated.name}.',
        ),
      );
    } on ApiException catch (error) {
      _emitActionFailure(SubjectTopicAction.update, error.message);
    } on Object {
      _emitActionFailure(
        SubjectTopicAction.update,
        'Không thể cập nhật chủ đề.',
      );
    }
  }

  bool _isValidName(String name) {
    final length = name.trim().length;
    return length > 0 && length <= 100;
  }

  void _emitSubjectFailure(String message) {
    emit(
      state.copyWith(
        subjectStatus: AcademicLoadStatus.failure,
        message: message,
      ),
    );
  }

  void _emitTopicFailure(String message) {
    emit(
      state.copyWith(
        topicStatus: AcademicLoadStatus.failure,
        message: message,
      ),
    );
  }

  void _emitActionFailure(SubjectTopicAction action, String message) {
    emit(
      state.copyWith(
        action: action,
        actionStatus: AcademicActionStatus.failure,
        message: message,
      ),
    );
  }

  void consumeAction() {
    emit(
      state.copyWith(
        action: SubjectTopicAction.none,
        actionStatus: AcademicActionStatus.idle,
        clearMessage: true,
      ),
    );
  }
}
