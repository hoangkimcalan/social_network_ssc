import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../model/question_review_models.dart';

class QuestionReviewRepository {
  const QuestionReviewRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<ReviewableSessionPage> getReviewableSessions({
    int? after,
    int limit = 10,
    int? courseClassId,
    String? sortBy,
    String? query,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.reviewableSessions,
      queryParameters: <String, dynamic>{
        if (after != null) 'after': after,
        'limit': limit,
        if (courseClassId != null) 'course_class_id': courseClassId,
        if (sortBy?.isNotEmpty == true) 'sort_by': sortBy,
        if (query?.trim().isNotEmpty == true) 'q': query!.trim(),
      },
    );
    return ReviewableSessionPage.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<ReviewSessionDetail> getSessionDetail(int sessionId) async {
    final response = await _apiClient.get(
      ApiPaths.reviewSessionById(sessionId),
    );
    return ReviewSessionDetail.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<ApproveQuestionsResult> approveQuestions(
    List<int> questionIds,
  ) async {
    final response = await _apiClient.post(
      ApiPaths.approveQuestions,
      data: <String, dynamic>{'question_ids': questionIds},
    );
    return ApproveQuestionsResult.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<void> rejectQuestions({
    required List<int> questionIds,
    String? rejectionCode,
    String? reason,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.rejectQuestions,
      data: <String, dynamic>{
        'question_ids': questionIds,
        if (rejectionCode?.isNotEmpty == true) 'rejection_code': rejectionCode,
        if (reason?.trim().isNotEmpty == true) 'reason': reason!.trim(),
      },
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> completeReview(int sessionId) async {
    final response = await _apiClient.post(
      ApiPaths.completeQuestionReview(sessionId),
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<EditReviewQuestionResult> updateQuestion(
    int questionId,
    EditReviewQuestionRequest request,
  ) async {
    final response = await _apiClient.put(
      ApiPaths.lecturerQuestionById(questionId),
      data: request.toJson(),
    );
    return EditReviewQuestionResult.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<void> retryDuplicateCheck(int questionId) async {
    final response = await _apiClient.post(
      ApiPaths.retryQuestionDuplicateCheck(questionId),
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<List<DuplicateMatch>> getDuplicateMatches({
    required int sessionId,
    required int questionId,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.questionDuplicateMatches(sessionId, questionId),
    );
    final data = ApiEnvelope.fromJson(response).requireDataList();
    return data
        .whereType<Map>()
        .map(
          (item) => DuplicateMatch.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
  }
}
