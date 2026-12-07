import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/core/constants/api_client.dart';
import 'package:socialnetwork/core/constants/api_paths.dart';
import 'package:socialnetwork/core/utilities/token_storage.dart';
import 'package:socialnetwork/modules/ai_integration/model/ai_models.dart';
import 'package:socialnetwork/modules/ai_integration/repository/ai_repository.dart';
import 'package:socialnetwork/modules/report/model/report_models.dart';
import 'package:socialnetwork/modules/report/repository/report_repository.dart';
import 'package:socialnetwork/modules/search/model/search_models.dart';
import 'package:socialnetwork/modules/search/repository/search_repository.dart';

void main() {
  late _FeatureApiClient apiClient;

  setUp(() {
    apiClient = _FeatureApiClient(
      TokenStorage(const FlutterSecureStorage()),
    );
  });

  tearDown(() => apiClient.close());

  test('AI refine parses BTProp audit and apply sends acknowledgement',
      () async {
    final repository = AiRepository(apiClient);
    final result = await repository.refineQuestion(
      questionId: 42,
      prompt: 'Làm rõ đề bài',
    );

    expect(apiClient.lastPostPath, ApiPaths.aiRefineQuestion(42));
    expect(apiClient.lastPostBody?['prompt'], 'Làm rõ đề bài');
    expect(result.editLogId, 105);
    expect(result.options.single.isCorrect, isTrue);
    expect(result.requiresAuditAcknowledgement, isTrue);

    await repository.applyResult(
      questionId: 42,
      editLogId: result.editLogId,
      approve: true,
      auditAcknowledged: true,
    );
    expect(apiClient.lastPostPath, ApiPaths.aiApplyQuestion(42));
    expect(apiClient.lastPostBody, <String, dynamic>{
      'edit_log_id': 105,
      'approve': true,
      'audit_acknowledged': true,
    });
  });

  test('global search supports mixed results, history and cursor', () async {
    final repository = SearchRepository(apiClient);
    final page = await repository.search(
      query: 'java',
      type: SearchEntityType.all,
      after: 10,
    );
    final suggestions = await repository.getSuggestions();
    await repository.recordSearch('java');
    await repository.deleteSavedSearch(7);

    expect(page.items.map((item) => item.type),
        <SearchEntityType>[SearchEntityType.user, SearchEntityType.post]);
    expect(page.after, 20);
    expect(page.hasNext, isTrue);
    expect(suggestions.saved.single.query, 'java');
    expect(suggestions.trending, contains('Spring Boot'));
    expect(apiClient.deletedPath, ApiPaths.savedSearchById(7));
  });

  test('report uploads private evidence then sends evidence key', () async {
    final repository = ReportRepository(apiClient);
    final key = await repository.uploadEvidence(
      bytes: <int>[1, 2, 3],
      fileName: 'evidence.png',
    );
    final result = await repository.createReport(
      targetType: ReportTargetType.post,
      targetId: 99,
      violationType: ReportViolationType.spam,
      description: 'Nội dung rác',
      evidenceKey: key,
    );

    expect(key, 'report-evidence/1/file');
    expect(apiClient.lastPostPath, ApiPaths.reports);
    expect(apiClient.lastPostBody?['target_type'], 'POST');
    expect(apiClient.lastPostBody?['violation_type'], 'SPAM');
    expect(
      apiClient.lastPostBody?['evidence_keys'],
      <String>['report-evidence/1/file'],
    );
    expect(result.reportId, 55);
  });

  test('AI result tolerates nullable metadata and unknown violations', () {
    final result = AiRefineResult.fromJson(<String, dynamic>{
      'edit_log_id': 2,
      'suggested_question': <String, dynamic>{
        'content': 'Câu hỏi',
        'options': <Object?>[],
      },
      'hallucination_audit': <String, dynamic>{
        'is_hallucinated': false,
        'confidence_score': 0.8,
      },
    });
    expect(result.content, 'Câu hỏi');
    expect(result.model, isNull);
    expect(result.violations, isEmpty);
  });
}

class _FeatureApiClient extends ApiClient {
  _FeatureApiClient(TokenStorage storage) : super(tokenStorage: storage);

  String? lastPostPath;
  Map<String, dynamic>? lastPostBody;
  String? deletedPath;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) async {
    if (path == ApiPaths.globalSearch) {
      return _success(<String, dynamic>{
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'type': 'USER',
            'relevance_score': 1,
            'user': <String, dynamic>{
              'user_id': 67,
              'full_name': 'Hoàng Kim Cả',
            },
          },
          <String, dynamic>{
            'type': 'POST',
            'relevance_score': 0.8,
            'post': <String, dynamic>{
              'post_id': 9,
              'author_name': 'Sinh viên',
              'content': 'Java',
            },
          },
        ],
        'pagination': <String, dynamic>{'after': 20, 'has_next': true},
        'total_hits': 2,
      });
    }
    if (path == ApiPaths.savedSearches) {
      return _success(<String, dynamic>{
        'saved_searches': <Map<String, dynamic>>[
          <String, dynamic>{
            'saved_search_id': 7,
            'query_text': 'java',
          },
        ],
        'trending_searches': <String>['Spring Boot'],
      });
    }
    throw StateError('Unexpected GET $path');
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    String? contentType,
    bool requiresAuth = true,
  }) async {
    lastPostPath = path;
    lastPostBody = data is Map ? Map<String, dynamic>.from(data) : null;
    if (path == ApiPaths.aiRefineQuestion(42)) {
      return _success(<String, dynamic>{
        'edit_log_id': 105,
        'suggested_question': <String, dynamic>{
          'content': 'Đề bài mới',
          'options': <Map<String, dynamic>>[
            <String, dynamic>{
              'key': 'A',
              'text': 'Đáp án',
              'is_correct': true,
            },
          ],
        },
        'hallucination_audit': <String, dynamic>{
          'is_hallucinated': true,
          'confidence_score': 0.6,
          'violations': <Map<String, dynamic>>[
            <String, dynamic>{
              'type': 'CONTRADICTION',
              'detail': 'Cần kiểm chứng',
              'severity': 'HIGH',
            },
          ],
        },
      });
    }
    if (path == ApiPaths.aiApplyQuestion(42)) {
      return _success(<String, dynamic>{
        'question_id': 42,
        'status': 'APPLIED',
        'confidence_score': 0.6,
        'hallucination': true,
      });
    }
    if (path == ApiPaths.reportEvidence) {
      return _success(<String, dynamic>{'key': 'report-evidence/1/file'});
    }
    if (path == ApiPaths.reports) {
      return _success(<String, dynamic>{
        'report_id': 55,
        'target_type': 'POST',
        'target_id': 99,
        'status': 'PENDING',
      });
    }
    return _success(null);
  }

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Object? data,
    bool requiresAuth = true,
  }) async {
    deletedPath = path;
    return _success(<String, dynamic>{'saved_search_id': 7});
  }

  Map<String, dynamic> _success(Object? data) => <String, dynamic>{
        'code': '1000',
        'message': 'SUCCESS',
        'data': data,
      };
}
