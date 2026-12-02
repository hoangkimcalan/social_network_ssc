import 'package:equatable/equatable.dart';

import '../model/question_review_models.dart';

enum QuestionReviewStatus { initial, loading, success, empty, failure }

enum QuestionReviewAction {
  none,
  loadList,
  loadMore,
  loadDetail,
  approve,
  reject,
  complete,
  updateQuestion,
  retryDuplicateCheck,
  loadDuplicateMatches,
}

enum QuestionReviewActionStatus { idle, loading, success, failure }

class QuestionReviewState extends Equatable {
  const QuestionReviewState({
    this.status = QuestionReviewStatus.initial,
    this.action = QuestionReviewAction.none,
    this.actionStatus = QuestionReviewActionStatus.idle,
    this.sessions = const <ReviewableSession>[],
    this.hasNext = false,
    this.after,
    this.detail,
    this.selectedQuestionIds = const <int>{},
    this.duplicateMatches = const <DuplicateMatch>[],
    this.message,
  });

  final QuestionReviewStatus status;
  final QuestionReviewAction action;
  final QuestionReviewActionStatus actionStatus;
  final List<ReviewableSession> sessions;
  final bool hasNext;
  final int? after;
  final ReviewSessionDetail? detail;
  final Set<int> selectedQuestionIds;
  final List<DuplicateMatch> duplicateMatches;
  final String? message;

  QuestionReviewState copyWith({
    QuestionReviewStatus? status,
    QuestionReviewAction? action,
    QuestionReviewActionStatus? actionStatus,
    List<ReviewableSession>? sessions,
    bool? hasNext,
    int? after,
    ReviewSessionDetail? detail,
    Set<int>? selectedQuestionIds,
    List<DuplicateMatch>? duplicateMatches,
    String? message,
    bool clearAfter = false,
    bool clearDetail = false,
    bool clearSelection = false,
    bool clearDuplicateMatches = false,
    bool clearMessage = false,
  }) {
    return QuestionReviewState(
      status: status ?? this.status,
      action: action ?? this.action,
      actionStatus: actionStatus ?? this.actionStatus,
      sessions: sessions ?? this.sessions,
      hasNext: hasNext ?? this.hasNext,
      after: clearAfter ? null : after ?? this.after,
      detail: clearDetail ? null : detail ?? this.detail,
      selectedQuestionIds: clearSelection
          ? const <int>{}
          : selectedQuestionIds ?? this.selectedQuestionIds,
      duplicateMatches: clearDuplicateMatches
          ? const <DuplicateMatch>[]
          : duplicateMatches ?? this.duplicateMatches,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        action,
        actionStatus,
        sessions,
        hasNext,
        after,
        detail,
        selectedQuestionIds,
        duplicateMatches,
        message,
      ];
}
