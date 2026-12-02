import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../model/academic_models.dart';

class AcademicRepository {
  const AcademicRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<CourseClass>> getCourseClasses({int? semesterId}) async {
    final response = await _apiClient.get(
      ApiPaths.courseClasses,
      queryParameters: <String, dynamic>{
        if (semesterId != null) 'semester_id': semesterId,
      },
    );
    return _parseList(response, CourseClass.fromJson);
  }

  Future<List<CourseClass>> getMyCourseClasses({
    int? semesterId,
    bool includeHistory = false,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.myCourseClasses,
      queryParameters: <String, dynamic>{
        if (semesterId != null) 'semester_id': semesterId,
        if (semesterId == null) 'include_history': includeHistory,
      },
    );
    return _parseList(response, CourseClass.fromJson);
  }

  Future<CourseClass> createCourseClass(
    CreateCourseClassRequest request,
  ) async {
    final response = await _apiClient.post(
      ApiPaths.courseClasses,
      data: request.toJson(),
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return CourseClass.fromJson(data);
  }

  Future<CourseClass> getCourseClassDetail(int courseClassId) async {
    final response = await _apiClient.get(
      ApiPaths.courseClassById(courseClassId),
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return CourseClass.fromJson(data);
  }

  Future<List<ClassStudent>> getClassStudents(int courseClassId) async {
    final response = await _apiClient.get(
      ApiPaths.courseClassStudents(courseClassId),
    );
    return _parseList(response, ClassStudent.fromJson);
  }

  Future<AssignStudentsResult> assignStudents(
    int courseClassId,
    AssignStudentsRequest request,
  ) async {
    final response = await _apiClient.post(
      ApiPaths.courseClassStudents(courseClassId),
      data: request.toJson(),
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return AssignStudentsResult.fromJson(data);
  }

  Future<List<LecturerSummary>> getLecturers() async {
    final response = await _apiClient.get(ApiPaths.courseClassLecturers);
    return _parseList(response, LecturerSummary.fromJson);
  }

  Future<List<SubjectCatalogItem>> getSubjects() async {
    final response = await _apiClient.get(ApiPaths.subjects);
    return _parseList(response, SubjectCatalogItem.fromJson);
  }

  Future<List<SubjectTopic>> getSubjectTopics(int subjectId) async {
    final response = await _apiClient.get(ApiPaths.subjectTopics(subjectId));
    return _parseList(response, SubjectTopic.fromJson);
  }

  Future<List<ManagedSubjectTopic>> getManagedSubjectTopics(
    int subjectId,
  ) async {
    final response = await _apiClient.get(
      ApiPaths.managedSubjectTopics(subjectId),
    );
    return _parseList(response, ManagedSubjectTopic.fromJson);
  }

  Future<ManagedSubjectTopic> createSubjectTopic(
    int subjectId,
    CreateTopicRequest request,
  ) async {
    final response = await _apiClient.post(
      ApiPaths.managedSubjectTopics(subjectId),
      data: request.toJson(),
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return ManagedSubjectTopic.fromJson(data);
  }

  Future<ManagedSubjectTopic> updateSubjectTopic(
    int subjectId,
    int topicId,
    UpdateTopicRequest request,
  ) async {
    final response = await _apiClient.put(
      ApiPaths.managedSubjectTopicById(subjectId, topicId),
      data: request.toJson(),
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return ManagedSubjectTopic.fromJson(data);
  }

  List<T> _parseList<T>(
    Map<String, dynamic> response,
    T Function(Map<String, dynamic>) parser,
  ) {
    final data = ApiEnvelope.fromJson(response).requireDataList();
    return data
        .whereType<Map>()
        .map((item) => parser(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }
}
