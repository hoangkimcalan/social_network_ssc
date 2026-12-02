import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../../academic_management/repository/academic_repository.dart';
import '../model/exam_models.dart';
import '../repository/exam_repository.dart';
import 'exam_state.dart';

class ExamCubit extends Cubit<ExamState> {
  ExamCubit(this._repository, this._academicRepository)
      : super(const ExamState());

  final ExamRepository _repository;
  final AcademicRepository _academicRepository;

  Future<void> loadExams() async {
    emit(
      state.copyWith(
        status: ExamStatus.loading,
        action: ExamAction.loadList,
        actionStatus: ExamActionStatus.loading,
        items: const <ExamSummary>[],
        clearAfter: true,
        clearMessage: true,
      ),
    );
    try {
      final page = await _repository.getMyExams();
      emit(
        state.copyWith(
          status: page.items.isEmpty ? ExamStatus.empty : ExamStatus.success,
          actionStatus: ExamActionStatus.success,
          items: page.items,
          after: page.after,
          hasNext: page.hasNext,
        ),
      );
    } on ApiException catch (error) {
      _failure(ExamAction.loadList, error.message);
    } on Object {
      _failure(ExamAction.loadList, 'Không thể tải danh sách đề thi.');
    }
  }

  Future<void> loadMore() async {
    if (!state.hasNext || state.actionStatus == ExamActionStatus.loading) {
      return;
    }
    emit(
      state.copyWith(
        action: ExamAction.loadMore,
        actionStatus: ExamActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      final page = await _repository.getMyExams(after: state.after);
      emit(
        state.copyWith(
          status: ExamStatus.success,
          actionStatus: ExamActionStatus.success,
          items: <ExamSummary>[
            ...state.items,
            ...page.items.where(
              (item) => state.items.every((current) => current.id != item.id),
            ),
          ],
          after: page.after,
          hasNext: page.hasNext,
        ),
      );
    } on ApiException catch (error) {
      _failure(ExamAction.loadMore, error.message, keepContent: true);
    } on Object {
      _failure(ExamAction.loadMore, 'Không thể tải thêm đề thi.',
          keepContent: true);
    }
  }

  Future<void> loadDetail(int examId) async {
    emit(
      state.copyWith(
        status: ExamStatus.loading,
        action: ExamAction.loadDetail,
        actionStatus: ExamActionStatus.loading,
        clearDetail: true,
        clearMessage: true,
      ),
    );
    try {
      final detail = await _repository.getExam(examId);
      emit(
        state.copyWith(
          status: ExamStatus.success,
          actionStatus: ExamActionStatus.success,
          detail: detail,
        ),
      );
    } on ApiException catch (error) {
      _failure(ExamAction.loadDetail, error.message);
    } on Object {
      _failure(ExamAction.loadDetail, 'Không thể tải chi tiết đề thi.');
    }
  }

  Future<void> prepareGenerator() async {
    emit(
      state.copyWith(
        status: ExamStatus.loading,
        action: ExamAction.prepare,
        actionStatus: ExamActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      final subjects = await _academicRepository.getSubjects();
      final classes = await _academicRepository.getMyCourseClasses();
      emit(
        state.copyWith(
          status: ExamStatus.success,
          actionStatus: ExamActionStatus.success,
          subjects: subjects,
          courseClasses: classes.where((item) => item.activeSemester).toList(),
        ),
      );
    } on ApiException catch (error) {
      _failure(ExamAction.prepare, error.message);
    } on Object {
      _failure(ExamAction.prepare, 'Không thể tải dữ liệu tạo đề.');
    }
  }

  Future<void> loadBankSummary(int subjectId) async {
    emit(
      state.copyWith(
        action: ExamAction.bank,
        actionStatus: ExamActionStatus.loading,
        clearBankSummary: true,
        clearMessage: true,
      ),
    );
    try {
      final summary = await _repository.getBankSummary(subjectId);
      emit(
        state.copyWith(
          actionStatus: ExamActionStatus.success,
          bankSummary: summary,
        ),
      );
    } on ApiException catch (error) {
      _failure(ExamAction.bank, error.message, keepContent: true);
    } on Object {
      _failure(ExamAction.bank, 'Không thể tải thống kê ngân hàng đề.',
          keepContent: true);
    }
  }

  Future<void> generate(GenerateExamRequest request) async {
    if (request.questionCount <= 0 || request.classIds.isEmpty) {
      _failure(
        ExamAction.generate,
        'Vui lòng chọn lớp và nhập số câu hỏi hợp lệ.',
        keepContent: true,
      );
      return;
    }
    if ((request.difficultyDistribution.total - 1).abs() > 0.001) {
      _failure(
        ExamAction.generate,
        'Tổng tỷ lệ độ khó phải bằng 100%.',
        keepContent: true,
      );
      return;
    }
    emit(
      state.copyWith(
        action: ExamAction.generate,
        actionStatus: ExamActionStatus.loading,
        clearDetail: true,
        clearMessage: true,
      ),
    );
    try {
      final detail = await _repository.generateExam(request);
      emit(
        state.copyWith(
          actionStatus: ExamActionStatus.success,
          detail: detail,
          message: 'Đã tạo đề thi thành công.',
        ),
      );
    } on ApiException catch (error) {
      _failure(ExamAction.generate, error.message, keepContent: true);
    } on Object {
      _failure(ExamAction.generate, 'Không thể tạo đề thi.', keepContent: true);
    }
  }

  Future<void> exportExam(
    int examId, {
    String format = 'pdf',
    bool includeAnswerKey = false,
  }) async {
    await _export(
      () => _repository.exportExam(
        examId,
        format: format,
        includeAnswerKey: includeAnswerKey,
      ),
    );
  }

  Future<void> exportQuestions({
    required int subjectId,
    String format = 'pdf',
    bool includeAnswer = true,
  }) async {
    await _export(
      () => _repository.exportQuestions(
        subjectId: subjectId,
        format: format,
        includeAnswer: includeAnswer,
      ),
    );
  }

  Future<void> _export(Future<ExportResult> Function() operation) async {
    emit(
      state.copyWith(
        action: ExamAction.export,
        actionStatus: ExamActionStatus.loading,
        clearExportResult: true,
        clearMessage: true,
      ),
    );
    try {
      final result = await operation();
      emit(
        state.copyWith(
          actionStatus: ExamActionStatus.success,
          exportResult: result,
          message: 'Đã tạo liên kết tải xuống.',
        ),
      );
    } on ApiException catch (error) {
      _failure(ExamAction.export, error.message, keepContent: true);
    } on Object {
      _failure(ExamAction.export, 'Không thể xuất tài liệu.',
          keepContent: true);
    }
  }

  void _failure(ExamAction action, String message, {bool keepContent = false}) {
    emit(
      state.copyWith(
        status: keepContent ? state.status : ExamStatus.failure,
        action: action,
        actionStatus: ExamActionStatus.failure,
        message: message,
      ),
    );
  }

  void consumeAction() {
    emit(
      state.copyWith(
        action: ExamAction.none,
        actionStatus: ExamActionStatus.idle,
        clearMessage: true,
        clearExportResult: true,
      ),
    );
  }
}
