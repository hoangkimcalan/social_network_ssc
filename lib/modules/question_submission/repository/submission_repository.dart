import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../model/submission_models.dart';

class SubmissionRepository {
  const SubmissionRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<EnrolledCourseClass>> getMyEnrolledCourseClasses() async {
    final response = await _apiClient.get(ApiPaths.enrolledCourseClasses);
    final data = ApiEnvelope.fromJson(response).requireDataList();
    return data
        .whereType<Map>()
        .map(
          (item) => EnrolledCourseClass.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  Future<ProposeSessionResult> proposeSession(
    ProposeSessionRequest request,
  ) async {
    final response = await _apiClient.post(
      ApiPaths.proposeSession,
      data: request.toJson(),
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return ProposeSessionResult.fromJson(data);
  }

  Future<SubmissionPage> getMySubmissions({
    int? after,
    int limit = 10,
    int? subjectId,
    String? status,
    String? query,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.submissions,
      queryParameters: <String, dynamic>{
        if (after != null) 'after': after,
        'limit': limit,
        if (subjectId != null) 'subject_id': subjectId,
        if (status?.isNotEmpty == true) 'status': status,
        if (query?.isNotEmpty == true) 'q': query,
      },
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return SubmissionPage.fromJson(data);
  }

  Future<SubmissionDetail> getMySubmissionDetail(int sessionId) async {
    final response = await _apiClient.get(ApiPaths.submissionById(sessionId));
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return SubmissionDetail.fromJson(data);
  }

  Future<void> updateMySubmission(
    int sessionId,
    UpdateSubmissionRequest request,
  ) async {
    final response = await _apiClient.put(
      ApiPaths.submissionById(sessionId),
      data: request.toJson(),
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> deleteMySubmission(int sessionId) async {
    final response =
        await _apiClient.delete(ApiPaths.submissionById(sessionId));
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<AnswerQuestionResult> answerQuestion(
    int questionId,
    AnswerQuestionRequest request,
  ) async {
    final response = await _apiClient.post(
      ApiPaths.answerQuestion(questionId),
      data: request.toJson(),
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return AnswerQuestionResult.fromJson(data);
  }

  Future<QuestionStatistics> getQuestionStatistics(int questionId) async {
    final response =
        await _apiClient.get(ApiPaths.questionStatistics(questionId));
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return QuestionStatistics.fromJson(data);
  }

  Future<RateQuestionResult> rateQuestion(
    int questionId,
    RateQuestionRequest request,
  ) async {
    final response = await _apiClient.post(
      ApiPaths.rateQuestion(questionId),
      data: request.toJson(),
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    return RateQuestionResult.fromJson(data);
  }
}
