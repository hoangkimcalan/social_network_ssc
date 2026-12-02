import 'package:equatable/equatable.dart';

import '../model/academic_models.dart';
import 'course_class_state.dart';

enum SubjectTopicAction { none, create, update }

class SubjectCatalogState extends Equatable {
  const SubjectCatalogState({
    this.subjectStatus = AcademicLoadStatus.initial,
    this.topicStatus = AcademicLoadStatus.initial,
    this.action = SubjectTopicAction.none,
    this.actionStatus = AcademicActionStatus.idle,
    this.subjects = const <SubjectCatalogItem>[],
    this.topics = const <SubjectTopic>[],
    this.managedTopics = const <ManagedSubjectTopic>[],
    this.message,
  });

  final AcademicLoadStatus subjectStatus;
  final AcademicLoadStatus topicStatus;
  final SubjectTopicAction action;
  final AcademicActionStatus actionStatus;
  final List<SubjectCatalogItem> subjects;
  final List<SubjectTopic> topics;
  final List<ManagedSubjectTopic> managedTopics;
  final String? message;

  SubjectCatalogState copyWith({
    AcademicLoadStatus? subjectStatus,
    AcademicLoadStatus? topicStatus,
    SubjectTopicAction? action,
    AcademicActionStatus? actionStatus,
    List<SubjectCatalogItem>? subjects,
    List<SubjectTopic>? topics,
    List<ManagedSubjectTopic>? managedTopics,
    String? message,
    bool clearMessage = false,
  }) {
    return SubjectCatalogState(
      subjectStatus: subjectStatus ?? this.subjectStatus,
      topicStatus: topicStatus ?? this.topicStatus,
      action: action ?? this.action,
      actionStatus: actionStatus ?? this.actionStatus,
      subjects: subjects ?? this.subjects,
      topics: topics ?? this.topics,
      managedTopics: managedTopics ?? this.managedTopics,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        subjectStatus,
        topicStatus,
        action,
        actionStatus,
        subjects,
        topics,
        managedTopics,
        message,
      ];
}
