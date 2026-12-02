import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/academic_models.dart';
import '../repository/academic_repository.dart';
import 'course_class_state.dart';

class CourseClassCubit extends Cubit<CourseClassState> {
  CourseClassCubit(this._repository) : super(const CourseClassState());

  final AcademicRepository _repository;

  Future<void> loadMyCourseClasses({bool includeHistory = false}) async {
    emit(
      state.copyWith(
        listStatus: AcademicLoadStatus.loading,
        courseClasses: const <CourseClass>[],
        clearMessage: true,
      ),
    );
    try {
      final courseClasses = await _repository.getMyCourseClasses(
        includeHistory: includeHistory,
      );
      emit(
        state.copyWith(
          listStatus: courseClasses.isEmpty
              ? AcademicLoadStatus.empty
              : AcademicLoadStatus.success,
          courseClasses: courseClasses,
        ),
      );
    } on ApiException catch (error) {
      _emitListFailure(error.message);
    } on Object {
      _emitListFailure('Không thể tải danh sách lớp học phần.');
    }
  }

  Future<void> loadCourseClasses({int? semesterId}) async {
    emit(
      state.copyWith(
        listStatus: AcademicLoadStatus.loading,
        courseClasses: const <CourseClass>[],
        clearMessage: true,
      ),
    );
    try {
      final courseClasses = await _repository.getCourseClasses(
        semesterId: semesterId,
      );
      emit(
        state.copyWith(
          listStatus: courseClasses.isEmpty
              ? AcademicLoadStatus.empty
              : AcademicLoadStatus.success,
          courseClasses: courseClasses,
        ),
      );
    } on ApiException catch (error) {
      _emitListFailure(error.message);
    } on Object {
      _emitListFailure('Không thể tải danh sách lớp học phần.');
    }
  }

  Future<void> loadDetail(int courseClassId) async {
    emit(
      state.copyWith(
        detailStatus: AcademicLoadStatus.loading,
        students: const <ClassStudent>[],
        clearDetail: true,
        clearMessage: true,
      ),
    );
    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        _repository.getCourseClassDetail(courseClassId),
        _repository.getClassStudents(courseClassId),
      ]);
      final detail = results[0] as CourseClass;
      final students = results[1] as List<ClassStudent>;
      emit(
        state.copyWith(
          detailStatus: AcademicLoadStatus.success,
          detail: detail,
          students: students,
        ),
      );
    } on ApiException catch (error) {
      _emitDetailFailure(error.message);
    } on Object {
      _emitDetailFailure('Không thể tải chi tiết lớp học phần.');
    }
  }

  Future<void> loadLecturers() async {
    emit(
      state.copyWith(
        lecturersStatus: AcademicLoadStatus.loading,
        lecturers: const <LecturerSummary>[],
        clearMessage: true,
      ),
    );
    try {
      final lecturers = await _repository.getLecturers();
      emit(
        state.copyWith(
          lecturersStatus: lecturers.isEmpty
              ? AcademicLoadStatus.empty
              : AcademicLoadStatus.success,
          lecturers: lecturers,
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          lecturersStatus: AcademicLoadStatus.failure,
          message: error.message,
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          lecturersStatus: AcademicLoadStatus.failure,
          message: 'Không thể tải danh sách giảng viên.',
        ),
      );
    }
  }

  Future<void> createCourseClass(CreateCourseClassRequest request) async {
    if (request.classCode.isEmpty || request.subjectId <= 0) {
      _emitActionFailure(
        CourseClassAction.create,
        'Vui lòng nhập đủ mã lớp và môn học.',
      );
      return;
    }
    emit(
      state.copyWith(
        action: CourseClassAction.create,
        actionStatus: AcademicActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      final created = await _repository.createCourseClass(request);
      emit(
        state.copyWith(
          action: CourseClassAction.create,
          actionStatus: AcademicActionStatus.success,
          courseClasses: <CourseClass>[created, ...state.courseClasses],
          listStatus: AcademicLoadStatus.success,
          message: 'Đã tạo lớp học phần ${created.classCode}.',
        ),
      );
    } on ApiException catch (error) {
      _emitActionFailure(CourseClassAction.create, error.message);
    } on Object {
      _emitActionFailure(
        CourseClassAction.create,
        'Không thể tạo lớp học phần.',
      );
    }
  }

  Future<void> assignStudents(
    int courseClassId,
    String studentCodesInput,
  ) async {
    final studentCodes = studentCodesInput
        .split(RegExp(r'[\s,;]+'))
        .map((code) => code.trim())
        .where((code) => code.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (studentCodes.isEmpty) {
      _emitActionFailure(
        CourseClassAction.assignStudents,
        'Vui lòng nhập ít nhất một mã số sinh viên.',
      );
      return;
    }
    final invalidCodes = studentCodes
        .where((code) => !RegExp(r'^\d{8,12}$').hasMatch(code))
        .toList(growable: false);
    if (invalidCodes.isNotEmpty) {
      _emitActionFailure(
        CourseClassAction.assignStudents,
        'Mã số sinh viên không đúng định dạng: ${invalidCodes.join(', ')}.',
      );
      return;
    }

    emit(
      state.copyWith(
        action: CourseClassAction.assignStudents,
        actionStatus: AcademicActionStatus.loading,
        clearAssignResult: true,
        clearMessage: true,
      ),
    );
    try {
      final result = await _repository.assignStudents(
        courseClassId,
        AssignStudentsRequest(studentCodes: studentCodes),
      );
      final refreshed = await Future.wait<Object>(<Future<Object>>[
        _repository.getCourseClassDetail(courseClassId),
        _repository.getClassStudents(courseClassId),
      ]);
      emit(
        state.copyWith(
          detailStatus: AcademicLoadStatus.success,
          detail: refreshed[0] as CourseClass,
          students: refreshed[1] as List<ClassStudent>,
          action: CourseClassAction.assignStudents,
          actionStatus: AcademicActionStatus.success,
          assignResult: result,
          message: _assignmentMessage(result),
        ),
      );
    } on ApiException catch (error) {
      _emitActionFailure(CourseClassAction.assignStudents, error.message);
    } on Object {
      _emitActionFailure(
        CourseClassAction.assignStudents,
        'Không thể thêm sinh viên vào lớp học phần.',
      );
    }
  }

  String _assignmentMessage(AssignStudentsResult result) {
    final parts = <String>['Đã thêm ${result.totalEnrolled} sinh viên'];
    if (result.alreadyEnrolledCount > 0) {
      parts.add('${result.alreadyEnrolledCount} sinh viên đã có trong lớp');
    }
    if (result.notFoundCount > 0) {
      parts.add('không tìm thấy ${result.notFoundCodes.join(', ')}');
    }
    return '${parts.join('; ')}.';
  }

  void _emitListFailure(String message) {
    emit(
      state.copyWith(
        listStatus: AcademicLoadStatus.failure,
        message: message,
      ),
    );
  }

  void _emitDetailFailure(String message) {
    emit(
      state.copyWith(
        detailStatus: AcademicLoadStatus.failure,
        message: message,
      ),
    );
  }

  void _emitActionFailure(CourseClassAction action, String message) {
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
        action: CourseClassAction.none,
        actionStatus: AcademicActionStatus.idle,
        clearAssignResult: true,
        clearMessage: true,
      ),
    );
  }
}
