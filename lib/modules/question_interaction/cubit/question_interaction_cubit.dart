import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/question_interaction_models.dart';
import '../repository/question_interaction_repository.dart';
import 'question_interaction_state.dart';

class QuestionInteractionCubit extends Cubit<QuestionInteractionState> {
  QuestionInteractionCubit(this._repository)
      : super(const QuestionInteractionState());

  final QuestionInteractionRepository _repository;

  Future<void> loadCatalog({String query = ''}) async {
    emit(
      state.copyWith(
        status: QuestionInteractionStatus.loading,
        action: QuestionInteractionAction.loadCatalog,
        actionStatus: QuestionInteractionActionStatus.loading,
        catalog: const <PracticeSet>[],
        query: query,
        clearAfter: true,
        clearMessage: true,
      ),
    );
    try {
      final page = await _repository.getPracticeCatalog(query: query);
      emit(
        state.copyWith(
          status: page.items.isEmpty
              ? QuestionInteractionStatus.empty
              : QuestionInteractionStatus.success,
          actionStatus: QuestionInteractionActionStatus.success,
          catalog: page.items,
          after: page.pagination.after,
          hasNext: page.pagination.hasNext,
        ),
      );
    } on ApiException catch (error) {
      _failure(QuestionInteractionAction.loadCatalog, error.message);
    } on Object {
      _failure(
        QuestionInteractionAction.loadCatalog,
        'Không thể tải danh mục luyện tập.',
      );
    }
  }

  Future<void> loadMoreCatalog() async {
    if (!state.hasNext ||
        state.actionStatus == QuestionInteractionActionStatus.loading) {
      return;
    }
    emit(
      state.copyWith(
        action: QuestionInteractionAction.loadMore,
        actionStatus: QuestionInteractionActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      final page = await _repository.getPracticeCatalog(
        after: state.after,
        query: state.query,
      );
      final items = <PracticeSet>[
        ...state.catalog,
        ...page.items.where(
          (item) => state.catalog.every(
            (current) => current.sessionId != item.sessionId,
          ),
        ),
      ];
      emit(
        state.copyWith(
          status: QuestionInteractionStatus.success,
          actionStatus: QuestionInteractionActionStatus.success,
          catalog: items,
          after: page.pagination.after,
          hasNext: page.pagination.hasNext,
        ),
      );
    } on ApiException catch (error) {
      _failure(
        QuestionInteractionAction.loadMore,
        error.message,
        keepContent: true,
      );
    } on Object {
      _failure(
        QuestionInteractionAction.loadMore,
        'Không thể tải thêm bộ câu hỏi.',
        keepContent: true,
      );
    }
  }

  Future<void> loadSession(int sessionId) async {
    emit(
      state.copyWith(
        status: QuestionInteractionStatus.loading,
        action: QuestionInteractionAction.loadSession,
        actionStatus: QuestionInteractionActionStatus.loading,
        clearSession: true,
        selectedOptions: const <int, Set<String>>{},
        clearMessage: true,
      ),
    );
    try {
      final session = await _repository.getSessionQuestions(sessionId);
      emit(
        state.copyWith(
          status: session.questions.isEmpty
              ? QuestionInteractionStatus.empty
              : QuestionInteractionStatus.success,
          actionStatus: QuestionInteractionActionStatus.success,
          session: session,
        ),
      );
    } on ApiException catch (error) {
      _failure(QuestionInteractionAction.loadSession, error.message);
    } on Object {
      _failure(
        QuestionInteractionAction.loadSession,
        'Không thể tải câu hỏi luyện tập.',
      );
    }
  }

  void toggleOption(int questionId, String optionKey, {bool multiple = false}) {
    final selections = state.selectedOptions.map(
      (key, value) => MapEntry<int, Set<String>>(key, Set<String>.from(value)),
    );
    final selected = selections.putIfAbsent(questionId, () => <String>{});
    if (!multiple) selected.clear();
    if (!selected.add(optionKey)) selected.remove(optionKey);
    emit(state.copyWith(selectedOptions: selections));
  }

  Future<void> answer(PracticeQuestion question) async {
    final selected = state.selectedOptions[question.id]?.toList() ?? <String>[];
    if (selected.isEmpty) {
      _failure(
        QuestionInteractionAction.answer,
        'Vui lòng chọn ít nhất một đáp án.',
        keepContent: true,
      );
      return;
    }
    emit(
      state.copyWith(
        action: QuestionInteractionAction.answer,
        actionStatus: QuestionInteractionActionStatus.loading,
        activeQuestionId: question.id,
        clearAnswerResult: true,
        clearMessage: true,
      ),
    );
    try {
      final result = await _repository.answerQuestion(
        question.id,
        AnswerQuestionRequest(
          selectedOptions: selected,
          questionUpdatedAt: question.updatedAt,
        ),
      );
      final currentSession = state.session;
      final updatedQuestions = currentSession?.questions
          .map(
            (item) => item.id == question.id
                ? item.afterAnswer(result, selected)
                : item,
          )
          .toList();
      emit(
        state.copyWith(
          actionStatus: QuestionInteractionActionStatus.success,
          session: currentSession?.copyWith(questions: updatedQuestions),
          answerResult: result,
          message: result.isCorrect
              ? 'Chính xác! Đáp án của bạn đúng.'
              : 'Đáp án chưa chính xác.',
        ),
      );
    } on ApiException catch (error) {
      _failure(QuestionInteractionAction.answer, error.message,
          keepContent: true);
    } on Object {
      _failure(
        QuestionInteractionAction.answer,
        'Không thể nộp câu trả lời.',
        keepContent: true,
      );
    }
  }

  Future<void> rate(int questionId, int rating, String comment) async {
    if (rating < 0 || rating > 4) {
      _failure(
        QuestionInteractionAction.rate,
        'Mức đánh giá phải từ 1 đến 5 sao.',
        keepContent: true,
      );
      return;
    }
    if (comment.length > 500) {
      _failure(
        QuestionInteractionAction.rate,
        'Nhận xét không được vượt quá 500 ký tự.',
        keepContent: true,
      );
      return;
    }
    await _runQuestionAction(
      action: QuestionInteractionAction.rate,
      questionId: questionId,
      operation: () async {
        final result = await _repository.rateQuestion(
          questionId,
          RateQuestionRequest(rating: rating, comment: comment),
        );
        final currentSession = state.session;
        final updatedQuestions = currentSession?.questions
            .map(
              (item) => item.id == questionId
                  ? item.afterRating(result, rating, comment)
                  : item,
            )
            .toList();
        emit(
          state.copyWith(
            actionStatus: QuestionInteractionActionStatus.success,
            session: currentSession?.copyWith(questions: updatedQuestions),
            rateResult: result,
            message: 'Đã lưu đánh giá câu hỏi.',
          ),
        );
      },
    );
  }

  Future<void> report(int questionId, String description) async {
    final normalized = description.trim();
    if (normalized.isEmpty || normalized.length > 500) {
      _failure(
        QuestionInteractionAction.report,
        'Mô tả lỗi phải có nội dung và không vượt quá 500 ký tự.',
        keepContent: true,
      );
      return;
    }
    await _runQuestionAction(
      action: QuestionInteractionAction.report,
      questionId: questionId,
      operation: () async {
        await _repository.reportQuestion(questionId, normalized);
        final currentSession = state.session;
        final updatedQuestions = currentSession?.questions
            .map(
              (item) => item.id == questionId ? item.afterReport() : item,
            )
            .toList();
        emit(
          state.copyWith(
            actionStatus: QuestionInteractionActionStatus.success,
            session: currentSession?.copyWith(questions: updatedQuestions),
            message: 'Đã ghi nhận báo lỗi câu hỏi.',
          ),
        );
      },
    );
  }

  Future<void> loadStatistics(int questionId) async {
    await _runQuestionAction(
      action: QuestionInteractionAction.statistics,
      questionId: questionId,
      operation: () async {
        final statistics = await _repository.getStatistics(questionId);
        emit(
          state.copyWith(
            actionStatus: QuestionInteractionActionStatus.success,
            statistics: statistics,
          ),
        );
      },
    );
  }

  Future<void> loadRatings(int questionId) async {
    await _runQuestionAction(
      action: QuestionInteractionAction.ratings,
      questionId: questionId,
      operation: () async {
        final ratings = await _repository.getRatings(questionId);
        emit(
          state.copyWith(
            actionStatus: QuestionInteractionActionStatus.success,
            ratings: ratings,
          ),
        );
      },
    );
  }

  Future<void> _runQuestionAction({
    required QuestionInteractionAction action,
    required int questionId,
    required Future<void> Function() operation,
  }) async {
    emit(
      state.copyWith(
        action: action,
        actionStatus: QuestionInteractionActionStatus.loading,
        activeQuestionId: questionId,
        clearMessage: true,
        clearRateResult: action == QuestionInteractionAction.rate,
        clearStatistics: action == QuestionInteractionAction.statistics,
        clearRatings: action == QuestionInteractionAction.ratings,
      ),
    );
    try {
      await operation();
    } on ApiException catch (error) {
      _failure(action, error.message, keepContent: true);
    } on Object {
      _failure(action, 'Không thể hoàn tất thao tác.', keepContent: true);
    }
  }

  void _failure(
    QuestionInteractionAction action,
    String message, {
    bool keepContent = false,
  }) {
    if (isClosed) return;
    emit(
      state.copyWith(
        status: keepContent ? state.status : QuestionInteractionStatus.failure,
        action: action,
        actionStatus: QuestionInteractionActionStatus.failure,
        message: message,
      ),
    );
  }

  void consumeAction() {
    emit(
      state.copyWith(
        action: QuestionInteractionAction.none,
        actionStatus: QuestionInteractionActionStatus.idle,
        clearActiveQuestionId: true,
        clearAnswerResult: true,
        clearRateResult: true,
        clearStatistics: true,
        clearRatings: true,
        clearMessage: true,
      ),
    );
  }
}
