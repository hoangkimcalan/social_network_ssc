import 'package:equatable/equatable.dart';

import '../model/academic_models.dart';

enum AcademicLoadStatus { initial, loading, success, empty, failure }

enum CourseClassAction { none, create, assignStudents }

enum AcademicActionStatus { idle, loading, success, failure }

class CourseClassState extends Equatable {
  const CourseClassState({
    this.listStatus = AcademicLoadStatus.initial,
    this.detailStatus = AcademicLoadStatus.initial,
    this.lecturersStatus = AcademicLoadStatus.initial,
    this.action = CourseClassAction.none,
    this.actionStatus = AcademicActionStatus.idle,
    this.courseClasses = const <CourseClass>[],
    this.students = const <ClassStudent>[],
    this.lecturers = const <LecturerSummary>[],
    this.detail,
    this.assignResult,
    this.message,
  });

  final AcademicLoadStatus listStatus;
  final AcademicLoadStatus detailStatus;
  final AcademicLoadStatus lecturersStatus;
  final CourseClassAction action;
  final AcademicActionStatus actionStatus;
  final List<CourseClass> courseClasses;
  final List<ClassStudent> students;
  final List<LecturerSummary> lecturers;
  final CourseClass? detail;
  final AssignStudentsResult? assignResult;
  final String? message;

  CourseClassState copyWith({
    AcademicLoadStatus? listStatus,
    AcademicLoadStatus? detailStatus,
    AcademicLoadStatus? lecturersStatus,
    CourseClassAction? action,
    AcademicActionStatus? actionStatus,
    List<CourseClass>? courseClasses,
    List<ClassStudent>? students,
    List<LecturerSummary>? lecturers,
    CourseClass? detail,
    AssignStudentsResult? assignResult,
    String? message,
    bool clearDetail = false,
    bool clearAssignResult = false,
    bool clearMessage = false,
  }) {
    return CourseClassState(
      listStatus: listStatus ?? this.listStatus,
      detailStatus: detailStatus ?? this.detailStatus,
      lecturersStatus: lecturersStatus ?? this.lecturersStatus,
      action: action ?? this.action,
      actionStatus: actionStatus ?? this.actionStatus,
      courseClasses: courseClasses ?? this.courseClasses,
      students: students ?? this.students,
      lecturers: lecturers ?? this.lecturers,
      detail: clearDetail ? null : detail ?? this.detail,
      assignResult:
          clearAssignResult ? null : assignResult ?? this.assignResult,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        listStatus,
        detailStatus,
        lecturersStatus,
        action,
        actionStatus,
        courseClasses,
        students,
        lecturers,
        detail,
        assignResult,
        message,
      ];
}
