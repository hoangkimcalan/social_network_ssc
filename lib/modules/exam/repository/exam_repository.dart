import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../model/exam_models.dart';

class ExamRepository {
  const ExamRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<ExamPage> getMyExams({
    int? after,
    int? before,
    int limit = 10,
    int? subjectId,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.myExams,
      queryParameters: <String, dynamic>{
        if (after != null) 'after': after,
        if (before != null) 'before': before,
        'limit': limit,
        if (subjectId != null) 'subject_id': subjectId,
      },
    );
    return ExamPage.fromJson(ApiEnvelope.fromJson(response).requireDataMap());
  }

  Future<ExamDetail> getExam(int examId) async {
    final response = await _apiClient.get(ApiPaths.examById(examId));
    return ExamDetail.fromJson(ApiEnvelope.fromJson(response).requireDataMap());
  }

  Future<ExamDetail> generateExam(GenerateExamRequest request) async {
    final response = await _apiClient.post(
      ApiPaths.generateExam,
      data: request.toJson(),
    );
    return ExamDetail.fromJson(ApiEnvelope.fromJson(response).requireDataMap());
  }

  Future<ExamBankSummary> getBankSummary(int subjectId) async {
    final response = await _apiClient.get(ApiPaths.examBankSummary(subjectId));
    return ExamBankSummary.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<ExportResult> exportExam(
    int examId, {
    String format = 'pdf',
    bool includeAnswerKey = false,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.exportExam(examId),
      queryParameters: <String, dynamic>{
        'format': format,
        'include_answer_key': includeAnswerKey,
      },
    );
    return ExportResult.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<ExportResult> exportQuestions({
    required int subjectId,
    String format = 'pdf',
    bool includeAnswer = true,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.exportQuestions,
      queryParameters: <String, dynamic>{
        'subject_id': subjectId,
        'format': format,
        'include_answer': includeAnswer,
      },
    );
    return ExportResult.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }
}
