import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/core/constants/api_paths.dart';
import 'package:socialnetwork/core/constants/api_response_codes.dart';
import 'package:socialnetwork/core/constants/app_routes.dart';
import 'package:socialnetwork/core/utilities/input_validators.dart';
import 'package:socialnetwork/modules/home/cubit/home_cubit.dart';
import 'package:socialnetwork/modules/home/cubit/home_state.dart';
import 'package:socialnetwork/modules/auth/model/auth_session.dart';
import 'package:socialnetwork/modules/profile/model/user_profile.dart';
import 'package:socialnetwork/modules/profile/model/update_profile_request.dart';
import 'package:socialnetwork/modules/question_submission/model/submission_models.dart';

void main() {
  group('API configuration', () {
    test('uses the required /api/v1 prefix', () {
      expect(ApiPaths.apiPrefix, '/api/v1');
      expect(ApiPaths.baseUrl, endsWith('/api/v1'));
      expect(ApiPaths.login, '/auth/login');
      expect(ApiPaths.userById(42), '/users/42');
      expect(ApiPaths.proposeSession, '/sessions/propose');
      expect(
        ApiPaths.submissionById(12),
        '/sessions/my-submissions/12',
      );
    });

    test('maps response codes supplied by the lecturer', () {
      expect(
          ApiResponseCodes.catalog[ApiResponseCodes.success]?.name, 'SUCCESS');
      expect(
        ApiResponseCodes.catalog[ApiResponseCodes.userNotFound]?.aliases,
        contains('USER_NOT_EXISTS'),
      );
      expect(
        ApiResponseCodes.catalog[ApiResponseCodes.hallucinationDetected]?.name,
        'HALLUCINATION_DETECTED',
      );
    });
  });

  test('home navigation starts on Home and can switch to Menu', () {
    final cubit = HomeCubit();

    expect(AppRoutes.home, '/home');
    expect(cubit.state.selectedTab, HomeTab.home);

    cubit.selectTab(HomeTab.menu);
    expect(cubit.state.selectedTab, HomeTab.menu);

    cubit.close();
  });

  group('Offline validation', () {
    test('validates email before a request', () {
      expect(InputValidators.email('invalid-email'), isNotNull);
      expect(InputValidators.email('lecturer@example.com'), isNull);
    });

    test('does not reject the special character in the test password', () {
      expect(InputValidators.loginPassword('Example@123456'), isNull);
    });
  });

  test('parses authentication response using snake_case', () {
    final session = AuthSession.fromJson(<String, dynamic>{
      'user_id': 7,
      'username': 'lecturer',
      'role': 'LECTURER',
      'access_token': 'access',
      'refresh_token': 'refresh',
      'verified': true,
      'profile_completed': true,
      'token_type': 'ACCESS',
      'account_state': 'ACTIVE',
    });

    expect(session.userId, 7);
    expect(session.role, 'LECTURER');
    expect(session.requiresPasswordChange, isFalse);
  });

  test('parses current and public profile response', () {
    final profile = UserProfile.fromJson(<String, dynamic>{
      'user_id': 9,
      'email': 'lecturer@mail.com',
      'full_name': 'Giảng viên',
      'role': 'LECTURER',
      'profile_completed': true,
      'verified': true,
      'total_proposed_questions': 12,
      'gamification_points': 4.5,
      'badges_count': 2,
      'friends_count': 10,
      'followers_count': 20,
      'following_count': 3,
      'relationships': <String, dynamic>{
        'is_friend': true,
        'is_following': true,
        'is_followed': false,
        'friend_request_status': 'ACCEPTED',
      },
    });

    expect(profile.userId, 9);
    expect(profile.gamificationPoints, 4.5);
    expect(profile.relationship?.isFriend, isTrue);
  });

  test('serializes profile update with snake_case fields', () {
    const request = UpdateProfileRequest(
      fullName: 'Nguyễn Văn A',
      avatarUrl: 'https://example.com/avatar.png',
      bio: 'Sinh viên HUST',
    );

    expect(request.toJson(), <String, dynamic>{
      'full_name': 'Nguyễn Văn A',
      'avatar_url': 'https://example.com/avatar.png',
      'bio': 'Sinh viên HUST',
    });
  });

  test('uses current OpenAPI contract for question proposals', () {
    const request = ProposeSessionRequest(
      title: 'Bộ câu hỏi chương 1',
      courseClassId: 100,
      questions: <ProposedQuestionInput>[
        ProposedQuestionInput(
          content: 'Câu hỏi?',
          options: <QuestionOptionInput>[
            QuestionOptionInput(key: 'A', text: 'Đúng', isCorrect: true),
          ],
          llmGenerated: false,
          confidence: 3,
        ),
      ],
    );

    final json = request.toJson();
    expect(json['course_class_id'], 100);
    expect(json, isNot(contains('subject_id')));
    expect(
      (json['questions'] as List<dynamic>).first,
      containsPair('llm_generated', false),
    );
  });

  test('parses cursor-based submission pages without duplicate assumptions',
      () {
    final page = SubmissionPage.fromJson(<String, dynamic>{
      'contents': <Map<String, dynamic>>[
        <String, dynamic>{
          'session_id': 101,
          'title': 'Ôn tập',
          'subject_code': 'IT3180',
          'status': 'PENDING',
          'question_counts': 3,
        },
      ],
      'pagination': <String, dynamic>{'after': 101, 'has_next': true},
    });

    expect(page.items.single.sessionId, 101);
    expect(page.after, 101);
    expect(page.hasNext, isTrue);
  });
}
