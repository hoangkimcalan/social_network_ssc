import 'package:equatable/equatable.dart';

class CourseClass extends Equatable {
  const CourseClass({
    required this.id,
    required this.classCode,
    required this.subjectId,
    required this.subjectCode,
    required this.subjectName,
    required this.semesterId,
    required this.semesterName,
    required this.activeSemester,
    required this.lecturerId,
    required this.lecturerName,
    required this.totalStudents,
    this.createdAt,
  });

  final int id;
  final String classCode;
  final int subjectId;
  final String subjectCode;
  final String subjectName;
  final int semesterId;
  final String semesterName;
  final bool activeSemester;
  final int lecturerId;
  final String lecturerName;
  final int totalStudents;
  final DateTime? createdAt;

  factory CourseClass.fromJson(Map<String, dynamic> json) {
    return CourseClass(
      id: _asInt(json['course_class_id']),
      classCode: json['class_code']?.toString() ?? '',
      subjectId: _asInt(json['subject_id']),
      subjectCode: json['subject_code']?.toString() ?? '',
      subjectName: json['subject_name']?.toString() ?? '',
      semesterId: _asInt(json['semester_id']),
      semesterName: json['semester_name']?.toString() ?? '',
      activeSemester: json['active_semester'] == true,
      lecturerId: _asInt(json['lecturer_id']),
      lecturerName: json['lecturer_name']?.toString() ?? '',
      totalStudents: _asInt(json['total_students']),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        classCode,
        subjectId,
        subjectCode,
        subjectName,
        semesterId,
        semesterName,
        activeSemester,
        lecturerId,
        lecturerName,
        totalStudents,
        createdAt,
      ];
}

class CreateCourseClassRequest extends Equatable {
  const CreateCourseClassRequest({
    required this.classCode,
    required this.subjectId,
    this.semesterId,
    this.lecturerId,
  });

  final String classCode;
  final int subjectId;
  final int? semesterId;
  final int? lecturerId;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'class_code': classCode.trim(),
        'subject_id': subjectId,
        if (semesterId != null) 'semester_id': semesterId,
        if (lecturerId != null) 'lecturer_id': lecturerId,
      };

  @override
  List<Object?> get props => <Object?>[
        classCode,
        subjectId,
        semesterId,
        lecturerId,
      ];
}

class ClassStudent extends Equatable {
  const ClassStudent({
    required this.userId,
    required this.studentCode,
    required this.fullName,
    required this.email,
    required this.className,
    required this.schoolFaculty,
    required this.major,
    this.dateOfBirth,
    this.enrolledAt,
  });

  final int userId;
  final String studentCode;
  final String fullName;
  final String email;
  final String className;
  final String schoolFaculty;
  final String major;
  final DateTime? dateOfBirth;
  final DateTime? enrolledAt;

  factory ClassStudent.fromJson(Map<String, dynamic> json) {
    return ClassStudent(
      userId: _asInt(json['user_id']),
      studentCode: json['student_code']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      className: json['class_name']?.toString() ?? '',
      schoolFaculty: json['school_faculty']?.toString() ?? '',
      major: json['major']?.toString() ?? '',
      dateOfBirth: DateTime.tryParse(
        json['date_of_birth']?.toString() ?? '',
      ),
      enrolledAt: DateTime.tryParse(json['enrolled_at']?.toString() ?? ''),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        userId,
        studentCode,
        fullName,
        email,
        className,
        schoolFaculty,
        major,
        dateOfBirth,
        enrolledAt,
      ];
}

class AssignStudentsRequest extends Equatable {
  const AssignStudentsRequest({
    this.studentCodes = const <String>[],
    this.studentUserIds = const <int>[],
  });

  final List<String> studentCodes;
  final List<int> studentUserIds;

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (studentCodes.isNotEmpty) 'student_codes': studentCodes,
        if (studentUserIds.isNotEmpty) 'student_user_ids': studentUserIds,
      };

  @override
  List<Object> get props => <Object>[studentCodes, studentUserIds];
}

class AssignStudentsResult extends Equatable {
  const AssignStudentsResult({
    required this.totalEnrolled,
    required this.alreadyEnrolledCount,
    required this.notFoundCount,
    required this.notFoundCodes,
  });

  final int totalEnrolled;
  final int alreadyEnrolledCount;
  final int notFoundCount;
  final List<String> notFoundCodes;

  factory AssignStudentsResult.fromJson(Map<String, dynamic> json) {
    return AssignStudentsResult(
      totalEnrolled: _asInt(json['total_enrolled']),
      alreadyEnrolledCount: _asInt(json['already_enrolled_count']),
      notFoundCount: _asInt(json['not_found_count']),
      notFoundCodes: _asStringList(json['not_found_codes']),
    );
  }

  @override
  List<Object> get props => <Object>[
        totalEnrolled,
        alreadyEnrolledCount,
        notFoundCount,
        notFoundCodes,
      ];
}

class LecturerSummary extends Equatable {
  const LecturerSummary({
    required this.id,
    required this.fullName,
    required this.email,
    required this.staffCode,
    required this.schoolFaculty,
  });

  final int id;
  final String fullName;
  final String email;
  final String staffCode;
  final String schoolFaculty;

  factory LecturerSummary.fromJson(Map<String, dynamic> json) {
    return LecturerSummary(
      id: _asInt(json['id']),
      fullName: json['full_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      staffCode: json['student_lecturer_code']?.toString() ?? '',
      schoolFaculty: json['school_faculty']?.toString() ?? '',
    );
  }

  @override
  List<Object> get props => <Object>[
        id,
        fullName,
        email,
        staffCode,
        schoolFaculty,
      ];
}

class SubjectCatalogItem extends Equatable {
  const SubjectCatalogItem({
    required this.id,
    required this.code,
    required this.name,
  });

  final int id;
  final String code;
  final String name;

  factory SubjectCatalogItem.fromJson(Map<String, dynamic> json) {
    return SubjectCatalogItem(
      id: _asInt(json['subject_id']),
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }

  @override
  List<Object> get props => <Object>[id, code, name];
}

class SubjectTopic extends Equatable {
  const SubjectTopic({
    required this.id,
    required this.name,
    required this.active,
  });

  final int id;
  final String name;
  final bool active;

  factory SubjectTopic.fromJson(Map<String, dynamic> json) {
    return SubjectTopic(
      id: _asInt(json['id']),
      name: json['name']?.toString() ?? '',
      active: json['active'] == true,
    );
  }

  @override
  List<Object> get props => <Object>[id, name, active];
}

class ManagedSubjectTopic extends SubjectTopic {
  const ManagedSubjectTopic({
    required super.id,
    required super.name,
    required super.active,
    required this.version,
  });

  final int version;

  factory ManagedSubjectTopic.fromJson(Map<String, dynamic> json) {
    return ManagedSubjectTopic(
      id: _asInt(json['id']),
      name: json['name']?.toString() ?? '',
      active: json['active'] == true,
      version: _asInt(json['version']),
    );
  }

  @override
  List<Object> get props => <Object>[...super.props, version];
}

class CreateTopicRequest extends Equatable {
  const CreateTopicRequest({required this.name, this.active = true});

  final String name;
  final bool active;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name.trim(),
        'active': active,
      };

  @override
  List<Object> get props => <Object>[name, active];
}

class UpdateTopicRequest extends Equatable {
  const UpdateTopicRequest({
    required this.name,
    required this.version,
    this.active,
  });

  final String name;
  final bool? active;
  final int version;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name.trim(),
        if (active != null) 'active': active,
        'version': version,
      };

  @override
  List<Object?> get props => <Object?>[name, active, version];
}

int _asInt(Object? value) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

List<String> _asStringList(Object? value) {
  if (value is! List) {
    return const <String>[];
  }
  return value
      .map((item) => item?.toString() ?? '')
      .where((item) => item.isNotEmpty)
      .toList(growable: false);
}
