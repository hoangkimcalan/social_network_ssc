import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../model/question_interaction_models.dart';

class QuestionInteractionRepository {
  const QuestionInteractionRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<PracticeCatalogPage> getPracticeCatalog({
    int? after,
    int limit = 10,
    int? subjectId,
    String? query,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.practiceCatalog,
      queryParameters: <String, dynamic>{
        if (after != null) 'after': after,
        'limit': limit,
        if (subjectId != null) 'subject_id': subjectId,
        if (query?.trim().isNotEmpty == true) 'q': query!.trim(),
      },
    );
    return PracticeCatalogPage.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<PracticeSession> getSessionQuestions(int sessionId) async {
    final response = await _apiClient.get(ApiPaths.sessionQuestions(sessionId));
    return PracticeSession.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<AnswerQuestionResult> answerQuestion(
    int questionId,
    AnswerQuestionRequest request,
  ) async {
    final response = await _apiClient.post(
      ApiPaths.answerQuestion(questionId),
      data: request.toJson(),
    );
    return AnswerQuestionResult.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<RateQuestionResult> rateQuestion(
    int questionId,
    RateQuestionRequest request,
  ) async {
    final response = await _apiClient.post(
      ApiPaths.rateQuestion(questionId),
      data: request.toJson(),
    );
    return RateQuestionResult.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<QuestionRatingPage> getRatings(
    int questionId, {
    int? after,
    int limit = 10,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.questionRatings(questionId),
      queryParameters: <String, dynamic>{
        if (after != null) 'after': after,
        'limit': limit,
      },
    );
    return QuestionRatingPage.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<void> reportQuestion(int questionId, String description) async {
    final response = await _apiClient.put(
      ApiPaths.reportQuestion(questionId),
      data: <String, dynamic>{'description': description.trim()},
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<QuestionStatistics> getStatistics(int questionId) async {
    final response = await _apiClient.get(
      ApiPaths.questionStatistics(questionId),
    );
    return QuestionStatistics.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }
}
