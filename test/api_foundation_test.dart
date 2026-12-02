import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:socialnetwork/core/constants/api_paths.dart';
import 'package:socialnetwork/core/constants/api_envelope.dart';
import 'package:socialnetwork/core/constants/api_response_codes.dart';
import 'package:socialnetwork/core/constants/app_routes.dart';
import 'package:socialnetwork/core/utilities/input_validators.dart';
import 'package:socialnetwork/core/utilities/app_dialog_action_row.dart';
import 'package:socialnetwork/core/utilities/question_status_badge.dart';
import 'package:socialnetwork/modules/academic_management/model/academic_models.dart';
import 'package:socialnetwork/modules/home/cubit/home_cubit.dart';
import 'package:socialnetwork/modules/home/cubit/home_state.dart';
import 'package:socialnetwork/modules/auth/model/auth_session.dart';
import 'package:socialnetwork/modules/badge/model/badge_models.dart';
import 'package:socialnetwork/modules/exam/model/exam_models.dart' as exam;
import 'package:socialnetwork/modules/gamification/model/gamification_models.dart'
    as game;
import 'package:socialnetwork/modules/profile/model/user_profile.dart';
import 'package:socialnetwork/modules/profile/model/update_profile_request.dart';
import 'package:socialnetwork/modules/profile/utilities/profile_view.dart';
import 'package:socialnetwork/modules/question_interaction/model/question_interaction_models.dart'
    as interaction;
import 'package:socialnetwork/modules/question_review/model/question_review_models.dart';
import 'package:socialnetwork/modules/question_review/utilities/question_reject_dialog.dart';
import 'package:socialnetwork/modules/question_review/utilities/question_review_labels.dart';
import 'package:socialnetwork/modules/question_submission/model/submission_models.dart';

void main() {
  group('API configuration', () {
    test('uses the required /api/v1 prefix', () {
      expect(ApiPaths.apiPrefix, '/api/v1');
      expect(ApiPaths.baseUrl, endsWith('/api/v1'));
      expect(ApiPaths.login, '/auth/login');
      expect(ApiPaths.nativeLogin, '/auth/native/login');
      expect(ApiPaths.nativeRefresh, '/auth/native/refresh');
      expect(ApiPaths.nativeLogout, '/auth/native/logout');
      expect(ApiPaths.userById(42), '/users/42');
      expect(ApiPaths.proposeSession, '/sessions/propose');
      expect(
        ApiPaths.enrolledCourseClasses,
        '/sessions/my-enrolled-course-classes',
      );
      expect(ApiPaths.mediaUpload, '/medias/upload');
      expect(
        ApiPaths.submissionById(12),
        '/sessions/my-submissions/12',
      );
      expect(ApiPaths.answerQuestion(105), '/questions/105/answer');
      expect(
        ApiPaths.questionStatistics(105),
        '/questions/105/statistics',
      );
      expect(ApiPaths.rateQuestion(105), '/questions/105/rate');
      expect(ApiPaths.questionRatings(105), '/questions/105/ratings');
      expect(ApiPaths.reportQuestion(105), '/questions/105/report');
      expect(ApiPaths.sessionQuestions(12), '/sessions/12/questions');
      expect(ApiPaths.practiceCatalog, '/sessions/practice-catalog');
      expect(ApiPaths.myExams, '/lecturer/exams/my-exams');
      expect(ApiPaths.generateExam, '/lecturer/exams/generate');
      expect(ApiPaths.examById(5), '/lecturer/exams/5');
      expect(ApiPaths.exportExam(5), '/lecturer/exams/5/export');
      expect(
        ApiPaths.examBankSummary(10),
        '/lecturer/exams/question-bank/10/summary',
      );
      expect(ApiPaths.exportQuestions, '/lecturer/questions/export');
      expect(ApiPaths.gameCheckIn, '/games/check-in');
      expect(ApiPaths.gameLeaderboard, '/games/leaderboard');
      expect(ApiPaths.game1Prediction, '/games/prediction/participants');
      expect(
        ApiPaths.game2Prediction,
        '/games/prediction/approved-questions',
      );
      expect(ApiPaths.game4Prediction, '/games/prediction/bank-size');
      expect(ApiPaths.game6Submit, '/games/prediction/submit');
      expect(ApiPaths.badges, '/badges');
      expect(ApiPaths.adminBadges, '/admin/badges');
      expect(
        ApiPaths.reviewQuestionError(105, 67),
        '/questions/105/ratings/67/review-error',
      );
      expect(
        ApiPaths.reviewableSessions,
        '/lecturer/sessions/reviewable',
      );
      expect(
        ApiPaths.reviewSessionById(12),
        '/lecturer/sessions/12',
      );
      expect(ApiPaths.approveQuestions, '/lecturer/sessions/approve');
      expect(ApiPaths.rejectQuestions, '/lecturer/sessions/reject');
      expect(
        ApiPaths.completeQuestionReview(12),
        '/lecturer/sessions/12/complete-review',
      );
      expect(
        ApiPaths.lecturerQuestionById(105),
        '/lecturer/questions/105',
      );
      expect(
        ApiPaths.retryQuestionDuplicateCheck(105),
        '/lecturer/questions/105/retry-duplicate-check',
      );
      expect(
        ApiPaths.questionDuplicateMatches(12, 105),
        '/lecturer/sessions/12/questions/105/duplicate-matches',
      );
      expect(ApiPaths.courseClasses, '/lecturer/course-classes');
      expect(
        ApiPaths.myCourseClasses,
        '/lecturer/course-classes/my-classes',
      );
      expect(
        ApiPaths.courseClassStudents(52),
        '/lecturer/course-classes/52/students',
      );
      expect(ApiPaths.subjects, '/subjects');
      expect(ApiPaths.subjectTopics(10), '/subjects/10/topics');
      expect(
        ApiPaths.managedSubjectTopicById(10, 37),
        '/lecturer/subjects/10/topics/37',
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

  test('restores authentication role from the current user profile', () {
    final session = AuthSession.fromProfile(
      profile: <String, dynamic>{
        'user_id': 69,
        'email': 'student@sis.hust.edu.vn',
        'role': 'STUDENT',
        'verified': true,
        'profile_completed': true,
      },
      accessToken: 'access',
      refreshToken: 'refresh',
    );

    expect(session.userId, 69);
    expect(session.username, 'student@sis.hust.edu.vn');
    expect(session.role, 'STUDENT');
    expect(session.accountState, 'ACTIVE');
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

  test('parses enrolled course classes returned as an envelope list', () {
    final data = ApiEnvelope.fromJson(<String, dynamic>{
      'code': '1000',
      'message': 'Thành công',
      'data': <Map<String, dynamic>>[
        <String, dynamic>{
          'course_class_id': 52,
          'class_code': '171149',
          'subject_id': 10,
          'subject_code': 'IT4788',
          'subject_name': 'Phát triển ứng dụng đa nền tảng',
          'semester_id': 20261,
          'semester_name': '2026.1',
          'active_semester': true,
          'can_propose': true,
        },
      ],
    }).requireDataList();
    final courseClass = EnrolledCourseClass.fromJson(
      Map<String, dynamic>.from(data.single as Map),
    );

    expect(courseClass.courseClassId, 52);
    expect(courseClass.classCode, '171149');
    expect(courseClass.subjectCode, 'IT4788');
    expect(courseClass.canPropose, isTrue);
  });

  test('serializes course class and student assignment contracts', () {
    const createRequest = CreateCourseClassRequest(
      classCode: '171149',
      subjectId: 10,
    );
    const assignRequest = AssignStudentsRequest(
      studentCodes: <String>['20200069'],
    );
    final result = AssignStudentsResult.fromJson(<String, dynamic>{
      'total_enrolled': 1,
      'already_enrolled_count': 0,
      'not_found_count': 0,
      'not_found_codes': <String>[],
    });

    expect(createRequest.toJson(), <String, dynamic>{
      'class_code': '171149',
      'subject_id': 10,
    });
    expect(assignRequest.toJson(), <String, dynamic>{
      'student_codes': <String>['20200069'],
    });
    expect(result.totalEnrolled, 1);
  });

  test('parses subjects and preserves topic version on update', () {
    final subject = SubjectCatalogItem.fromJson(<String, dynamic>{
      'subject_id': 10,
      'code': 'IT4788',
      'name': 'Phát triển ứng dụng đa nền tảng',
    });
    final topic = ManagedSubjectTopic.fromJson(<String, dynamic>{
      'id': 37,
      'name': 'Flutter state management',
      'active': true,
      'version': 2,
    });
    final updateRequest = UpdateTopicRequest(
      name: topic.name,
      active: false,
      version: topic.version,
    );

    expect(subject.code, 'IT4788');
    expect(topic.version, 2);
    expect(updateRequest.toJson(), <String, dynamic>{
      'name': 'Flutter state management',
      'active': false,
      'version': 2,
    });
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

  test('serializes submission updates using the current contract', () {
    const request = UpdateSubmissionRequest(
      title: 'Bộ câu hỏi đã sửa',
      questions: <UpdateSubmissionQuestionInput>[
        UpdateSubmissionQuestionInput(
          questionId: 105,
          content: 'Nội dung đã sửa?',
          options: <QuestionOptionInput>[
            QuestionOptionInput(key: 'A', text: 'Đúng', isCorrect: true),
          ],
          difficulty: 'MEDIUM',
          source: 'HOMO_SAPIENS',
          confidence: 3.5,
        ),
      ],
    );

    final json = request.toJson();
    final question =
        (json['questions'] as List<dynamic>).single as Map<String, dynamic>;
    expect(question['question_id'], 105);
    expect(question['source'], 'HOMO_SAPIENS');
    expect(question['confidence'], 3.5);
  });

  test('serializes multi-option answers and stale-data timestamp', () {
    final request = AnswerQuestionRequest(
      selectedOptions: const <String>['A', 'C'],
      questionUpdatedAt: DateTime.utc(2026, 10, 6, 8),
    );

    expect(request.toJson(), <String, dynamic>{
      'selected_options': <String>['A', 'C'],
      'question_updated_at': '2026-10-06T08:00:00.000Z',
    });
  });

  test('parses question statistics maps from the response', () {
    final statistics = QuestionStatistics.fromJson(<String, dynamic>{
      'total_answer': 150,
      'correct_rate': 0.78,
      'option_distribution': <String, dynamic>{'A': 117, 'B': 33},
      'rating_summary': <String, dynamic>{
        'avg_rating': 3.85,
        'total_ratings': 42,
        'distribution': <String, dynamic>{'4': 20},
      },
    });

    expect(statistics.totalAnswers, 150);
    expect(statistics.optionDistribution['A'], 117);
    expect(statistics.averageRating, 3.85);
    expect(statistics.ratingDistribution['4'], 20);
  });

  test('serializes and parses the current question rating contract', () {
    const request = RateQuestionRequest(rating: 4, comment: 'Rõ ràng');
    final result = RateQuestionResult.fromJson(<String, dynamic>{
      'new_avg_rating': 3.75,
      'new_rating_count': 12,
    });

    expect(request.toJson(), <String, dynamic>{
      'rating': 4,
      'comment': 'Rõ ràng',
    });
    expect(result.averageRating, 3.75);
    expect(result.ratingCount, 12);
  });

  test('parses lecturer review data without exposing question source', () {
    final page = ReviewableSessionPage.fromJson(<String, dynamic>{
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'session_id': 12,
          'topic': 'Hệ điều hành',
          'subject_code': 'IT4788',
          'class_code': '171146',
          'semester_name': '20261',
          'title': 'Chương 3',
          'status': 'REVIEWING',
          'author': <String, dynamic>{'full_name': 'A8F2C1'},
        },
      ],
      'pagination': <String, dynamic>{'after': 12, 'has_next': true},
    });
    final detail = ReviewSessionDetail.fromJson(<String, dynamic>{
      'subject_id': 10,
      'session_status': 'REVIEWING',
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'question_id': 105,
          'topic_id': 37,
          'content': 'Câu hỏi?',
          'image_urls': <String>['https://example.com/question.png'],
          'source': 'LLM',
          'can_retry_duplicate_check': true,
          'options': <Map<String, dynamic>>[
            <String, dynamic>{
              'key': 'A',
              'text': 'Đúng',
              'is_correct': true,
            },
          ],
          'correct_answer': 'A',
          'difficulty': 'MEDIUM',
          'status': 'PENDING',
          'duplicate_check_status': 'COMPLETE',
        },
      ],
    });

    expect(page.items.single.author.displayName, 'A8F2C1');
    expect(page.hasNext, isTrue);
    expect(detail.questions.single.questionId, 105);
    expect(detail.questions.single.topicId, 37);
    expect(detail.questions.single.imageUrls, hasLength(1));
    expect(detail.questions.single.canRetryDuplicateCheck, isTrue);
    expect(
      detail.questions.single.toString(),
      isNot(contains('LLM')),
    );
  });

  test('serializes lecturer question edits and parses duplicate matches', () {
    const request = EditReviewQuestionRequest(
      topicId: 37,
      content: 'Câu hỏi đã chỉnh sửa?',
      explanation: 'Lời giải',
      difficulty: 'HARD',
      autoApprove: true,
      options: <EditQuestionOption>[
        EditQuestionOption(key: 'A', text: 'Đúng', isCorrect: true),
        EditQuestionOption(key: 'B', text: 'Sai', isCorrect: false),
      ],
    );
    final match = DuplicateMatch.fromJson(<String, dynamic>{
      'question_id': 208,
      'content': 'Câu hỏi tương tự?',
      'image_urls': <String>['https://example.com/match.png'],
      'options': <Map<String, dynamic>>[
        <String, dynamic>{
          'key': 'A',
          'text': 'Đáp án',
          'is_correct': true,
        },
      ],
      'explanation': 'Giải thích',
    });

    expect(request.toJson(), <String, dynamic>{
      'topic_id': 37,
      'content': 'Câu hỏi đã chỉnh sửa?',
      'options': <Map<String, dynamic>>[
        <String, dynamic>{
          'key': 'A',
          'text': 'Đúng',
          'is_correct': true,
        },
        <String, dynamic>{
          'key': 'B',
          'text': 'Sai',
          'is_correct': false,
        },
      ],
      'explanation': 'Lời giải',
      'difficulty': 'HARD',
      'auto_approve': true,
    });
    expect(match.questionId, 208);
    expect(match.options.single.isCorrect, isTrue);
    expect(match.imageUrls, hasLength(1));
  });

  test('translates lecturer rejection codes for display', () {
    expect(
      QuestionReviewLabels.rejectionReason('INCORRECT_ANSWER'),
      'Đáp án không chính xác',
    );
    expect(
      QuestionReviewLabels.rejectionReason('AMBIGUOUS_OR_INCOMPLETE'),
      'Câu hỏi mơ hồ hoặc chưa đầy đủ',
    );
  });

  testWidgets('dialog action buttons share one row equally', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: AppDialogActionRow(
              cancelLabel: 'Hủy',
              actionLabel: 'Từ chối',
              onCancel: () {},
              onAction: () {},
            ),
          ),
        ),
      ),
    );

    final cancelWidth = tester.getSize(find.byType(OutlinedButton)).width;
    final actionWidth = tester.getSize(find.byType(FilledButton)).width;
    expect(cancelWidth, actionWidth);
  });

  testWidgets('question statuses use Vietnamese labels and icons',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              QuestionStatusBadge(status: 'APPROVED'),
              QuestionStatusBadge(status: 'REJECTED'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Đã duyệt'), findsOneWidget);
    expect(find.text('Đã từ chối'), findsOneWidget);
    expect(find.text('APPROVED'), findsNothing);
    expect(find.text('REJECTED'), findsNothing);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(find.byIcon(Icons.cancel_rounded), findsOneWidget);
  });

  testWidgets('reject action closes only the dialog route', (tester) async {
    QuestionRejectionResult? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: <Widget>[
                const Text('Màn chi tiết kiểm duyệt'),
                FilledButton(
                  onPressed: () async {
                    result = await showDialog<QuestionRejectionResult>(
                      context: context,
                      builder: (_) => const QuestionRejectDialog(),
                    );
                  },
                  child: const Text('Mở hộp thoại'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Mở hộp thoại'));
    await tester.pumpAndSettle();
    expect(find.byType(QuestionRejectDialog), findsOneWidget);

    await tester.tap(find.text('Từ chối'));
    await tester.pumpAndSettle();

    expect(find.byType(QuestionRejectDialog), findsNothing);
    expect(find.text('Màn chi tiết kiểm duyệt'), findsOneWidget);
    expect(result?.code, 'UNSPECIFIED');
    expect(tester.takeException(), isNull);
  });

  test('parses the current practice session contract', () {
    final session = interaction.PracticeSession.fromJson(<String, dynamic>{
      'session_id': 12,
      'session_code': 'IT3080_12',
      'title': 'Ôn tập chương 3',
      'subject_id': 10,
      'subject_name': 'Hệ điều hành',
      'subject_code': 'IT3080',
      'total_questions': 1,
      'questions': <Map<String, dynamic>>[
        <String, dynamic>{
          'question_id': 105,
          'question_code': 'IT3080_105',
          'content': 'Câu hỏi?',
          'updated_at': '2026-10-06T09:00:00Z',
          'options': <Map<String, dynamic>>[
            <String, dynamic>{'key': 'A', 'text': 'Đáp án A'},
          ],
          'my_interaction': <String, dynamic>{'answered': false},
          'hidden_fields': <String, dynamic>{},
        },
      ],
    });
    final request = interaction.AnswerQuestionRequest(
      selectedOptions: const <String>['A'],
      questionUpdatedAt: session.questions.single.updatedAt,
    );

    expect(session.questions.single.id, 105);
    expect(session.questions.single.options.single.key, 'A');
    expect(request.toJson()['selected_options'], <String>['A']);
    expect(request.toJson()['question_updated_at'], '2026-10-06T09:00:00.000Z');
  });

  test('marks a question as rated immediately after a successful request', () {
    final question = interaction.PracticeQuestion.fromJson(<String, dynamic>{
      'question_id': 105,
      'question_code': 'IT3080_105',
      'content': 'Câu hỏi?',
      'my_interaction': <String, dynamic>{'rated': false},
      'hidden_fields': <String, dynamic>{},
      'rating_count': 3,
    });

    final updated = question.afterRating(
      const interaction.RateQuestionResult(average: 3.5, count: 4),
      3,
      'Câu hỏi rõ ràng',
    );

    expect(updated.interaction.rated, isTrue);
    expect(updated.interaction.myRating, 3);
    expect(updated.interaction.ratingComment, 'Câu hỏi rõ ràng');
    expect(updated.ratingCount, 4);
  });

  testWidgets('question count on profile opens the sent-question list',
      (tester) async {
    var tapped = false;
    final profile = UserProfile.fromJson(<String, dynamic>{
      'user_id': 67,
      'full_name': 'Hoàng Kim Cả',
      'role': 'STUDENT',
      'total_proposed_questions': 6,
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileView(
            profile: profile,
            onQuestionsTap: () => tapped = true,
            postsSection: const Text('Bài viết trên trang cá nhân'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Câu hỏi'));
    await tester.pump();

    expect(tapped, isTrue);
    expect(find.text('Bài viết trên trang cá nhân'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('serializes exam generation and parses exam detail', () {
    const request = exam.GenerateExamRequest(
      subjectId: 10,
      questionCount: 40,
      difficultyDistribution: exam.DifficultyDistribution(
        easy: 0.3,
        medium: 0.5,
        hard: 0.2,
      ),
      classIds: <int>[101, 102],
    );
    final detail = exam.ExamDetail.fromJson(<String, dynamic>{
      'exam_id': 5,
      'title': 'Đề giữa kỳ',
      'subject_name': 'Hệ điều hành',
      'question_count': 1,
      'statistic': <String, dynamic>{'easy_count': 1},
      'questions': <Map<String, dynamic>>[
        <String, dynamic>{
          'order': 1,
          'question_id': 105,
          'content': 'Câu hỏi?',
          'difficulty': 'EASY',
          'topic': 'CPU',
          'options': <Map<String, dynamic>>[
            <String, dynamic>{
              'key': 'A',
              'text': 'Đúng',
              'is_correct': true,
            },
          ],
        },
      ],
    });

    expect(request.difficultyDistribution.total, 1);
    expect(request.toJson()['class_ids'], <int>[101, 102]);
    expect(detail.id, 5);
    expect(detail.questions.single.options.single.isCorrect, isTrue);
  });

  test('serializes gamification requests using the current contract', () {
    const game1 = game.Game1PredictionRequest(courseClassId: 52, count: 35);
    const game2 = game.Game2PredictionRequest(
      sessionId: 12,
      llmCount: 2,
      humanCount: 3,
    );
    const game6 = game.Game6SubmitRequest(
      sessionId: 8,
      questionIds: <int>[105, 106],
    );
    const review = game.ReviewQuestionErrorRequest(
      confirmed: true,
      notes: 'Đã kiểm tra',
    );

    expect(game1.toJson(), <String, dynamic>{
      'course_class_id': 52,
      'predicted_count': 35,
    });
    expect(game2.toJson(), <String, dynamic>{
      'session_id': 12,
      'predicted_llm_count': 2,
      'predicted_human_count': 3,
    });
    expect(game6.toJson()['selected_llm_question_ids'], <int>[105, 106]);
    expect(review.toJson()['is_comfirmed'], isTrue);
  });

  test('parses check-in, leaderboard and prediction history', () {
    final checkIn = game.CheckInStatus.fromJson(<String, dynamic>{
      'current_streak': 7,
      'has_checked_in_today': false,
      'today': '2026-12-02',
    });
    final leaderboard = game.LeaderboardPage.fromJson(<String, dynamic>{
      'entries': <Map<String, dynamic>>[
        <String, dynamic>{
          'rank': 1,
          'user_id': 67,
          'full_name': 'Sinh viên A',
          'total_points': 25.5,
          'is_current_user': true,
        },
      ],
      'my_rank': <String, dynamic>{
        'rank': 1,
        'total_points': 25.5,
        'top_percent': 1.5,
        'total_participants': 100,
      },
      'pagination': <String, dynamic>{'after': 67, 'has_next': false},
    });

    expect(checkIn.currentStreak, 7);
    expect(checkIn.hasCheckedInToday, isFalse);
    expect(leaderboard.entries.single.isCurrentUser, isTrue);
    expect(leaderboard.myRank?.rank, 1);
  });

  test('serializes badge criteria and parses badge catalog records', () {
    final request = SaveBadgeRequest(
      name: 'Chuyên gia đề xuất',
      description: 'Đạt 10 câu được duyệt',
      tier: 'GOLD',
      triggerEvent: 'APPROVED_QUESTIONS',
      criteria: BadgeCriteriaFactory.counter(
        threshold: 10,
        targetRole: 'STUDENT',
      ),
    );
    final badge = BadgeDefinition.fromJson(<String, dynamic>{
      'badge_id': 1,
      'name': 'Chuyên gia đề xuất',
      'badge_tier': 'GOLD',
      'badge_trigger_event': 'APPROVED_QUESTIONS',
      'criteria': <String, dynamic>{
        'type': 'COUNTER_THRESHOLD',
        'threshold': 10,
      },
      'total_earned_users': 5,
      'active': true,
    });

    expect(request.toJson()['badge_tier'], 'GOLD');
    expect(
      (request.toJson()['criteria'] as Map<String, dynamic>)['threshold'],
      10,
    );
    expect(badge.id, 1);
    expect(badge.totalEarnedUsers, 5);
    expect(badge.active, isTrue);
  });
}
