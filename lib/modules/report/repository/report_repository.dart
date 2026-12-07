import 'package:dio/dio.dart';

import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../model/report_models.dart';

class ReportRepository {
  const ReportRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<String> uploadEvidence({
    required List<int> bytes,
    required String fileName,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.reportEvidence,
      contentType: Headers.multipartFormDataContentType,
      data: FormData.fromMap(<String, dynamic>{
        'file': MultipartFile.fromBytes(bytes, filename: fileName),
      }),
    );
    final data = ApiEnvelope.fromJson(response).requireDataMap();
    final key = data['key']?.toString().trim() ?? '';
    if (key.isEmpty) {
      throw const FormatException('Máy chủ không trả về khóa ảnh bằng chứng.');
    }
    return key;
  }

  Future<ReportResult> createReport({
    required ReportTargetType targetType,
    required int targetId,
    required ReportViolationType violationType,
    String? description,
    String? evidenceKey,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.reports,
      data: <String, dynamic>{
        'target_type': targetType.apiValue,
        'target_id': targetId,
        'violation_type': violationType.apiValue,
        if (description?.trim().isNotEmpty == true)
          'description': description!.trim(),
        if (evidenceKey?.isNotEmpty == true)
          'evidence_keys': <String>[evidenceKey!],
      },
    );
    return ReportResult.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }
}
