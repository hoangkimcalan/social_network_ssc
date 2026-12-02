import 'package:equatable/equatable.dart';

import '../../academic_management/model/academic_models.dart';
import '../model/exam_models.dart';

enum ExamStatus { initial, loading, success, empty, failure }

enum ExamAction {
  none,
  loadList,
  loadMore,
  loadDetail,
  prepare,
  bank,
  generate,
  export
}

enum ExamActionStatus { idle, loading, success, failure }

class ExamState extends Equatable {
  const ExamState({
    this.status = ExamStatus.initial,
    this.action = ExamAction.none,
    this.actionStatus = ExamActionStatus.idle,
    this.items = const <ExamSummary>[],
    this.hasNext = false,
    this.after,
    this.detail,
    this.subjects = const <SubjectCatalogItem>[],
    this.courseClasses = const <CourseClass>[],
    this.bankSummary,
    this.exportResult,
    this.message,
  });

  final ExamStatus status;
  final ExamAction action;
  final ExamActionStatus actionStatus;
  final List<ExamSummary> items;
  final bool hasNext;
  final int? after;
  final ExamDetail? detail;
  final List<SubjectCatalogItem> subjects;
  final List<CourseClass> courseClasses;
  final ExamBankSummary? bankSummary;
  final ExportResult? exportResult;
  final String? message;

  ExamState copyWith({
    ExamStatus? status,
    ExamAction? action,
    ExamActionStatus? actionStatus,
    List<ExamSummary>? items,
    bool? hasNext,
    int? after,
    ExamDetail? detail,
    List<SubjectCatalogItem>? subjects,
    List<CourseClass>? courseClasses,
    ExamBankSummary? bankSummary,
    ExportResult? exportResult,
    String? message,
    bool clearAfter = false,
    bool clearDetail = false,
    bool clearBankSummary = false,
    bool clearExportResult = false,
    bool clearMessage = false,
  }) {
    return ExamState(
      status: status ?? this.status,
      action: action ?? this.action,
      actionStatus: actionStatus ?? this.actionStatus,
      items: items ?? this.items,
      hasNext: hasNext ?? this.hasNext,
      after: clearAfter ? null : after ?? this.after,
      detail: clearDetail ? null : detail ?? this.detail,
      subjects: subjects ?? this.subjects,
      courseClasses: courseClasses ?? this.courseClasses,
      bankSummary: clearBankSummary ? null : bankSummary ?? this.bankSummary,
      exportResult:
          clearExportResult ? null : exportResult ?? this.exportResult,
      message: clearMessage ? null : message ?? this.message,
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
        subjects,
        courseClasses,
        bankSummary,
        exportResult,
        message,
      ];
}
