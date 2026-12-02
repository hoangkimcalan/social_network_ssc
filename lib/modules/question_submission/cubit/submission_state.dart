import 'package:equatable/equatable.dart';

import '../model/submission_models.dart';

enum SubmissionStatus { initial, loading, success, empty, failure }

enum CourseClassStatus { initial, loading, success, empty, failure }

enum SubmissionAction {
  none,
  loadList,
  loadMore,
  loadDetail,
  propose,
  update,
  delete,
  answer,
  rate,
  loadStatistics,
}

enum SubmissionActionStatus { idle, loading, success, failure }

class SubmissionState extends Equatable {
  const SubmissionState({
    this.status = SubmissionStatus.initial,
    this.action = SubmissionAction.none,
    this.actionStatus = SubmissionActionStatus.idle,
    this.items = const <SubmissionSummary>[],
    this.hasNext = false,
    this.after,
    this.detail,
    this.proposeResult,
    this.message,
    this.activeQuestionId,
    this.answerResult,
    this.rateResult,
    this.statistics,
    this.courseClassStatus = CourseClassStatus.initial,
    this.courseClasses = const <EnrolledCourseClass>[],
    this.selectedCourseClassId,
    this.courseClassMessage,
  });

  final SubmissionStatus status;
  final SubmissionAction action;
  final SubmissionActionStatus actionStatus;
  final List<SubmissionSummary> items;
  final bool hasNext;
  final int? after;
  final SubmissionDetail? detail;
  final ProposeSessionResult? proposeResult;
  final String? message;
  final int? activeQuestionId;
  final AnswerQuestionResult? answerResult;
  final RateQuestionResult? rateResult;
  final QuestionStatistics? statistics;
  final CourseClassStatus courseClassStatus;
  final List<EnrolledCourseClass> courseClasses;
  final int? selectedCourseClassId;
  final String? courseClassMessage;

  SubmissionState copyWith({
    SubmissionStatus? status,
    SubmissionAction? action,
    SubmissionActionStatus? actionStatus,
    List<SubmissionSummary>? items,
    bool? hasNext,
    int? after,
    SubmissionDetail? detail,
    ProposeSessionResult? proposeResult,
    String? message,
    int? activeQuestionId,
    AnswerQuestionResult? answerResult,
    RateQuestionResult? rateResult,
    QuestionStatistics? statistics,
    CourseClassStatus? courseClassStatus,
    List<EnrolledCourseClass>? courseClasses,
    int? selectedCourseClassId,
    String? courseClassMessage,
    bool clearAfter = false,
    bool clearDetail = false,
    bool clearProposeResult = false,
    bool clearMessage = false,
    bool clearActiveQuestionId = false,
    bool clearAnswerResult = false,
    bool clearRateResult = false,
    bool clearStatistics = false,
    bool clearSelectedCourseClassId = false,
    bool clearCourseClassMessage = false,
  }) {
    return SubmissionState(
      status: status ?? this.status,
      action: action ?? this.action,
      actionStatus: actionStatus ?? this.actionStatus,
      items: items ?? this.items,
      hasNext: hasNext ?? this.hasNext,
      after: clearAfter ? null : after ?? this.after,
      detail: clearDetail ? null : detail ?? this.detail,
      proposeResult:
          clearProposeResult ? null : proposeResult ?? this.proposeResult,
      message: clearMessage ? null : message ?? this.message,
      activeQuestionId: clearActiveQuestionId
          ? null
          : activeQuestionId ?? this.activeQuestionId,
      answerResult:
          clearAnswerResult ? null : answerResult ?? this.answerResult,
      rateResult: clearRateResult ? null : rateResult ?? this.rateResult,
      statistics: clearStatistics ? null : statistics ?? this.statistics,
      courseClassStatus: courseClassStatus ?? this.courseClassStatus,
      courseClasses: courseClasses ?? this.courseClasses,
      selectedCourseClassId: clearSelectedCourseClassId
          ? null
          : selectedCourseClassId ?? this.selectedCourseClassId,
      courseClassMessage: clearCourseClassMessage
          ? null
          : courseClassMessage ?? this.courseClassMessage,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        action,
        actionStatus,
        items,
        hasNext,
        after,
        detail,
        proposeResult,
        message,
        activeQuestionId,
        answerResult,
        rateResult,
        statistics,
        courseClassStatus,
        courseClasses,
        selectedCourseClassId,
        courseClassMessage,
      ];
}
