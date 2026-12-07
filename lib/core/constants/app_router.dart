import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../modules/academic_management/cubit/course_class_cubit.dart';
import '../../modules/academic_management/cubit/subject_catalog_cubit.dart';
import '../../modules/academic_management/model/academic_models.dart';
import '../../modules/academic_management/repository/academic_repository.dart';
import '../../modules/academic_management/screen/course_class_detail_screen.dart';
import '../../modules/academic_management/screen/course_classes_screen.dart';
import '../../modules/academic_management/screen/create_course_class_screen.dart';
import '../../modules/academic_management/screen/subject_catalog_screen.dart';
import '../../modules/academic_management/screen/subject_topics_screen.dart';
import '../../modules/ai_integration/cubit/ai_cubit.dart';
import '../../modules/ai_integration/repository/ai_repository.dart';
import '../../modules/ai_integration/screen/ai_refine_screen.dart';
import '../../modules/auth/cubit/auth_cubit.dart';
import '../../modules/auth/cubit/auth_state.dart';
import '../../modules/auth/screen/change_password_screen.dart';
import '../../modules/auth/screen/login_screen.dart';
import '../../modules/auth/screen/splash_screen.dart';
import '../../modules/badge/cubit/badge_cubit.dart';
import '../../modules/badge/repository/badge_repository.dart';
import '../../modules/badge/screen/badge_screen.dart';
import '../../modules/chat/cubit/chat_cubit.dart';
import '../../modules/chat/cubit/conversation_list_cubit.dart';
import '../../modules/chat/repository/chat_repository.dart';
import '../../modules/chat/screen/chat_screen.dart';
import '../../modules/chat/screen/conversations_screen.dart';
import '../../modules/exam/cubit/exam_cubit.dart';
import '../../modules/exam/repository/exam_repository.dart';
import '../../modules/exam/screen/exam_detail_screen.dart';
import '../../modules/exam/screen/exam_list_screen.dart';
import '../../modules/exam/screen/generate_exam_screen.dart';
import '../../modules/exam/screen/question_bank_export_screen.dart';
import '../../modules/friendship/cubit/friendship_cubit.dart';
import '../../modules/friendship/repository/friendship_repository.dart';
import '../../modules/friendship/screen/friendship_screen.dart';
import '../../modules/gamification/cubit/gamification_cubit.dart';
import '../../modules/gamification/repository/gamification_repository.dart';
import '../../modules/gamification/screen/gamification_screen.dart';
import '../../modules/home/cubit/home_cubit.dart';
import '../../modules/home/screen/home_shell_screen.dart';
import '../../modules/lecture_video/cubit/lecture_video_cubit.dart';
import '../../modules/lecture_video/repository/lecture_video_repository.dart';
import '../../modules/lecture_video/screen/lecture_video_upload_screen.dart';
import '../../modules/notification/cubit/notification_cubit.dart';
import '../../modules/notification/repository/notification_repository.dart';
import '../../modules/notification/repository/push_notification_service.dart';
import '../../modules/notification/screen/notification_settings_screen.dart';
import '../../modules/profile/cubit/profile_cubit.dart';
import '../../modules/profile/repository/user_repository.dart';
import '../../modules/profile/screen/edit_profile_screen.dart';
import '../../modules/profile/screen/profile_screen.dart';
import '../../modules/profile/screen/public_profile_screen.dart';
import '../../modules/post/cubit/feed_cubit.dart';
import '../../modules/post/cubit/post_composer_cubit.dart';
import '../../modules/post/cubit/post_detail_cubit.dart';
import '../../modules/post/cubit/profile_posts_cubit.dart';
import '../../modules/post/repository/post_repository.dart';
import '../../modules/post/screen/post_composer_screen.dart';
import '../../modules/post/screen/post_detail_screen.dart';
import '../../modules/post/screen/post_image_viewer_screen.dart';
import '../../modules/question_interaction/cubit/question_interaction_cubit.dart';
import '../../modules/question_interaction/repository/question_interaction_repository.dart';
import '../../modules/question_interaction/screen/practice_catalog_screen.dart';
import '../../modules/question_interaction/screen/practice_session_screen.dart';
import '../../modules/question_review/cubit/question_review_cubit.dart';
import '../../modules/question_review/repository/question_review_repository.dart';
import '../../modules/question_review/screen/duplicate_matches_screen.dart';
import '../../modules/question_review/screen/edit_review_question_screen.dart';
import '../../modules/question_review/screen/question_review_detail_screen.dart';
import '../../modules/question_review/screen/question_review_list_screen.dart';
import '../../modules/question_submission/cubit/submission_cubit.dart';
import '../../modules/question_submission/repository/submission_repository.dart';
import '../../modules/question_submission/screen/propose_submission_screen.dart';
import '../../modules/question_submission/screen/edit_submission_screen.dart';
import '../../modules/question_submission/screen/submission_detail_screen.dart';
import '../../modules/question_submission/screen/submissions_screen.dart';
import '../../modules/relationship/cubit/relationship_cubit.dart';
import '../../modules/relationship/repository/relationship_repository.dart';
import '../../modules/relationship/screen/blocked_users_screen.dart';
import '../../modules/relationship/screen/follow_relationships_screen.dart';
import '../../modules/report/cubit/report_cubit.dart';
import '../../modules/report/model/report_models.dart';
import '../../modules/report/repository/report_repository.dart';
import '../../modules/report/screen/report_screen.dart';
import '../../modules/search/cubit/search_cubit.dart';
import '../../modules/search/repository/search_repository.dart';
import '../../modules/search/screen/global_search_screen.dart';
import '../utilities/go_router_refresh_stream.dart';
import 'app_routes.dart';

class AppRouter {
  AppRouter(this._authCubit, this._pushNotificationService) {
    _refreshStream = GoRouterRefreshStream(_authCubit.stream);
    router = GoRouter(
      initialLocation: AppRoutes.splash,
      refreshListenable: _refreshStream,
      redirect: _redirect,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.splash,
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (context, state) {
            return MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<HomeCubit>(create: (context) => HomeCubit()),
                BlocProvider<ProfileCubit>(
                  create: (context) => ProfileCubit(
                    context.read<UserRepository>(),
                    context.read<RelationshipRepository>(),
                  )..loadCurrentUser(),
                ),
                BlocProvider<FeedCubit>(
                  create: (context) => FeedCubit(
                    context.read<PostRepository>(),
                    userId: _authCubit.state.session?.userId ?? 0,
                  )..loadFeed(),
                ),
                BlocProvider<FriendshipCubit>(
                  create: (context) =>
                      FriendshipCubit(context.read<FriendshipRepository>())
                        ..load(),
                ),
                BlocProvider<ConversationListCubit>(
                  create: (context) => ConversationListCubit(
                    context.read<ChatRepository>(),
                    currentUserId: _authCubit.state.session?.userId ?? 0,
                  )..load(),
                ),
                BlocProvider<NotificationCubit>(
                  create: (context) => NotificationCubit(
                    context.read<NotificationRepository>(),
                    userId: _authCubit.state.session?.userId ?? 0,
                    refreshRequests: _pushNotificationService.refreshRequests,
                  )..loadNotifications(),
                ),
              ],
              child: const HomeShellScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.profile,
          builder: (context, state) => MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<ProfileCubit>(
                create: (context) => ProfileCubit(
                  context.read<UserRepository>(),
                  context.read<RelationshipRepository>(),
                )..loadCurrentUser(),
              ),
              BlocProvider<ProfilePostsCubit>(
                create: (context) =>
                    ProfilePostsCubit(context.read<PostRepository>())..load(),
              ),
            ],
            child: const ProfileScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.userSearch,
          builder: (context, state) => BlocProvider<SearchCubit>(
            create: (context) => SearchCubit(
              context.read<SearchRepository>(),
            ),
            child: const GlobalSearchScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.report,
          builder: (context, state) {
            final type = ReportTargetTypeX.tryParse(
              state.uri.queryParameters['targetType'] ?? '',
            );
            final id = int.tryParse(
              state.uri.queryParameters['targetId'] ?? '',
            );
            if (type == null || id == null || id <= 0) {
              return const _InvalidReportTargetScreen();
            }
            return BlocProvider<ReportCubit>(
              create: (context) => ReportCubit(
                context.read<ReportRepository>(),
              ),
              child: ReportScreen(targetType: type, targetId: id),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.createPost,
          builder: (context, state) => BlocProvider<PostComposerCubit>(
            create: (context) => PostComposerCubit(
              context.read<PostRepository>(),
            ),
            child: const PostComposerScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.uploadLectureVideo,
          builder: (context, state) {
            final role = _authCubit.state.session?.role.toUpperCase() ?? '';
            return BlocProvider<LectureVideoCubit>(
              create: (context) => LectureVideoCubit(
                repository: context.read<LectureVideoRepository>(),
                postRepository: context.read<PostRepository>(),
                academicRepository: context.read<AcademicRepository>(),
                isAdmin: role == 'ADMIN',
              )..loadSubjects(),
              child: const LectureVideoUploadScreen(),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutes.posts}/:postId/edit',
          builder: (context, state) {
            final postId = int.tryParse(state.pathParameters['postId'] ?? '');
            if (postId == null || postId <= 0) {
              return const _InvalidPostIdScreen();
            }
            return BlocProvider<PostComposerCubit>(
              create: (context) => PostComposerCubit(
                context.read<PostRepository>(),
              )..loadForEdit(postId),
              child: PostComposerScreen(postId: postId),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutes.posts}/:postId',
          builder: (context, state) {
            final postId = int.tryParse(state.pathParameters['postId'] ?? '');
            if (postId == null || postId <= 0) {
              return const _InvalidPostIdScreen();
            }
            return BlocProvider<PostDetailCubit>(
              create: (context) => PostDetailCubit(
                context.read<PostRepository>(),
              )..load(postId),
              child: PostDetailScreen(postId: postId),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.imageViewer,
          builder: (context, state) {
            final extra = state.extra;
            final data = extra is Map
                ? Map<String, dynamic>.from(extra)
                : const <String, dynamic>{};
            final urls = data['urls'] is List
                ? (data['urls'] as List).map((item) => item.toString()).toList()
                : const <String>[];
            final index = data['index'] is int ? data['index'] as int : 0;
            return PostImageViewerScreen(
              urls: urls,
              initialIndex: index.clamp(
                0,
                urls.isEmpty ? 0 : urls.length - 1,
              ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.editProfile,
          builder: (context, state) {
            return BlocProvider<ProfileCubit>(
              create: (context) => ProfileCubit(
                context.read<UserRepository>(),
                context.read<RelationshipRepository>(),
              )..loadCurrentUser(),
              child: const EditProfileScreen(),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutes.profile}/:userId',
          builder: (context, state) {
            final userId = int.tryParse(state.pathParameters['userId'] ?? '');
            if (userId == null || userId <= 0) {
              return const _InvalidUserIdScreen();
            }
            return MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<ProfileCubit>(
                  create: (context) => ProfileCubit(
                    context.read<UserRepository>(),
                    context.read<RelationshipRepository>(),
                  )..loadUserById(userId),
                ),
                BlocProvider<ProfilePostsCubit>(
                  create: (context) => ProfilePostsCubit(
                    context.read<PostRepository>(),
                    profileUserId: userId,
                  )..load(),
                ),
              ],
              child: PublicProfileScreen(userId: userId),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.friendships,
          builder: (context, state) => BlocProvider<FriendshipCubit>(
            create: (context) =>
                FriendshipCubit(context.read<FriendshipRepository>())..load(),
            child: const FriendshipScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.follows,
          builder: (context, state) {
            final initialTab = int.tryParse(
                  state.uri.queryParameters['tab'] ?? '',
                ) ??
                0;
            return BlocProvider<RelationshipCubit>(
              create: (context) =>
                  RelationshipCubit(context.read<RelationshipRepository>())
                    ..loadFollows(),
              child: FollowRelationshipsScreen(initialTab: initialTab),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.blockedUsers,
          builder: (context, state) => BlocProvider<RelationshipCubit>(
            create: (context) =>
                RelationshipCubit(context.read<RelationshipRepository>())
                  ..loadBlockedUsers(),
            child: const BlockedUsersScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.conversations,
          builder: (context, state) => BlocProvider<ConversationListCubit>(
            create: (context) => ConversationListCubit(
              context.read<ChatRepository>(),
              currentUserId: _authCubit.state.session?.userId ?? 0,
            )..load(),
            child: const ConversationsScreen(),
          ),
        ),
        GoRoute(
          path: '${AppRoutes.conversations}/direct/:targetUserId',
          builder: (context, state) {
            final targetUserId =
                int.tryParse(state.pathParameters['targetUserId'] ?? '');
            if (targetUserId == null || targetUserId <= 0) {
              return const _InvalidConversationIdScreen();
            }
            final extra = state.extra is Map
                ? Map<String, dynamic>.from(state.extra! as Map)
                : const <String, dynamic>{};
            return BlocProvider<ChatCubit>(
              create: (context) => ChatCubit(
                context.read<ChatRepository>(),
                currentUserId: _authCubit.state.session?.userId ?? 0,
              )..openDirect(
                  targetUserId: targetUserId,
                  targetName: extra['title']?.toString() ?? 'Tin nhắn',
                  targetAvatarUrl: extra['avatar_url']?.toString(),
                ),
              child: const ChatScreen(),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutes.conversations}/:conversationId',
          builder: (context, state) {
            final conversationId =
                int.tryParse(state.pathParameters['conversationId'] ?? '');
            if (conversationId == null || conversationId <= 0) {
              return const _InvalidConversationIdScreen();
            }
            final extra = state.extra is Map
                ? Map<String, dynamic>.from(state.extra! as Map)
                : const <String, dynamic>{};
            return BlocProvider<ChatCubit>(
              create: (context) => ChatCubit(
                context.read<ChatRepository>(),
                currentUserId: _authCubit.state.session?.userId ?? 0,
              )..openConversation(
                  conversationId: conversationId,
                  title: extra['title']?.toString(),
                  avatarUrl: extra['avatar_url']?.toString(),
                ),
              child: const ChatScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.changePassword,
          builder: (context, state) => const ChangePasswordScreen(),
        ),
        GoRoute(
          path: AppRoutes.submissions,
          builder: (context, state) {
            return BlocProvider<SubmissionCubit>(
              create: (context) =>
                  SubmissionCubit(context.read<SubmissionRepository>())
                    ..loadSubmissions(),
              child: const SubmissionsScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.proposeSubmission,
          builder: (context, state) {
            return BlocProvider<SubmissionCubit>(
              create: (context) =>
                  SubmissionCubit(context.read<SubmissionRepository>())
                    ..loadEnrolledCourseClasses(),
              child: const ProposeSubmissionScreen(),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutes.submissions}/:sessionId/edit',
          builder: (context, state) {
            final sessionId =
                int.tryParse(state.pathParameters['sessionId'] ?? '');
            if (sessionId == null || sessionId <= 0) {
              return const _InvalidSessionIdScreen();
            }
            return BlocProvider<SubmissionCubit>(
              create: (context) =>
                  SubmissionCubit(context.read<SubmissionRepository>())
                    ..loadDetail(sessionId),
              child: EditSubmissionScreen(sessionId: sessionId),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutes.submissions}/:sessionId',
          builder: (context, state) {
            final sessionId =
                int.tryParse(state.pathParameters['sessionId'] ?? '');
            if (sessionId == null || sessionId <= 0) {
              return const _InvalidSessionIdScreen();
            }
            return BlocProvider<SubmissionCubit>(
              create: (context) =>
                  SubmissionCubit(context.read<SubmissionRepository>())
                    ..loadDetail(sessionId),
              child: SubmissionDetailScreen(sessionId: sessionId),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.questionReviews,
          builder: (context, state) {
            return BlocProvider<QuestionReviewCubit>(
              create: (context) => QuestionReviewCubit(
                context.read<QuestionReviewRepository>(),
              )..loadSessions(),
              child: const QuestionReviewListScreen(),
            );
          },
        ),
        GoRoute(
          path:
              '${AppRoutes.questionReviews}/:sessionId/questions/:questionId/edit',
          builder: (context, state) {
            final sessionId =
                int.tryParse(state.pathParameters['sessionId'] ?? '');
            final questionId =
                int.tryParse(state.pathParameters['questionId'] ?? '');
            if (sessionId == null || sessionId <= 0) {
              return const _InvalidSessionIdScreen();
            }
            if (questionId == null || questionId <= 0) {
              return const _InvalidQuestionIdScreen();
            }
            return MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<QuestionReviewCubit>(
                  create: (context) => QuestionReviewCubit(
                    context.read<QuestionReviewRepository>(),
                  )..loadDetail(sessionId),
                ),
                BlocProvider<SubjectCatalogCubit>(
                  create: (context) => SubjectCatalogCubit(
                    context.read<AcademicRepository>(),
                  ),
                ),
              ],
              child: EditReviewQuestionScreen(
                sessionId: sessionId,
                questionId: questionId,
              ),
            );
          },
        ),
        GoRoute(
          path:
              '${AppRoutes.questionReviews}/:sessionId/questions/:questionId/duplicate-matches',
          builder: (context, state) {
            final sessionId =
                int.tryParse(state.pathParameters['sessionId'] ?? '');
            final questionId =
                int.tryParse(state.pathParameters['questionId'] ?? '');
            if (sessionId == null || sessionId <= 0) {
              return const _InvalidSessionIdScreen();
            }
            if (questionId == null || questionId <= 0) {
              return const _InvalidQuestionIdScreen();
            }
            return BlocProvider<QuestionReviewCubit>(
              create: (context) => QuestionReviewCubit(
                context.read<QuestionReviewRepository>(),
              )..loadDuplicateMatches(
                  sessionId: sessionId,
                  questionId: questionId,
                ),
              child: DuplicateMatchesScreen(
                sessionId: sessionId,
                questionId: questionId,
              ),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutes.questionReviews}/questions/:questionId/ai-refine',
          builder: (context, state) {
            final questionId =
                int.tryParse(state.pathParameters['questionId'] ?? '');
            if (questionId == null || questionId <= 0) {
              return const _InvalidQuestionIdScreen();
            }
            return BlocProvider<AiCubit>(
              create: (context) => AiCubit(context.read<AiRepository>()),
              child: AiRefineScreen(questionId: questionId),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutes.questionReviews}/:sessionId',
          builder: (context, state) {
            final sessionId =
                int.tryParse(state.pathParameters['sessionId'] ?? '');
            if (sessionId == null || sessionId <= 0) {
              return const _InvalidSessionIdScreen();
            }
            return BlocProvider<QuestionReviewCubit>(
              create: (context) => QuestionReviewCubit(
                context.read<QuestionReviewRepository>(),
              )..loadDetail(sessionId),
              child: QuestionReviewDetailScreen(sessionId: sessionId),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.courseClasses,
          builder: (context, state) {
            return BlocProvider<CourseClassCubit>(
              create: (context) => CourseClassCubit(
                context.read<AcademicRepository>(),
              )..loadMyCourseClasses(),
              child: const CourseClassesScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.createCourseClass,
          builder: (context, state) {
            final isAdmin =
                _authCubit.state.session?.role.toUpperCase() == 'ADMIN';
            return MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<CourseClassCubit>(
                  create: (context) {
                    final cubit = CourseClassCubit(
                      context.read<AcademicRepository>(),
                    );
                    if (isAdmin) {
                      cubit.loadLecturers();
                    }
                    return cubit;
                  },
                ),
                BlocProvider<SubjectCatalogCubit>(
                  create: (context) => SubjectCatalogCubit(
                    context.read<AcademicRepository>(),
                  )..loadSubjects(),
                ),
              ],
              child: CreateCourseClassScreen(isAdmin: isAdmin),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutes.courseClasses}/:courseClassId',
          builder: (context, state) {
            final courseClassId = int.tryParse(
              state.pathParameters['courseClassId'] ?? '',
            );
            if (courseClassId == null || courseClassId <= 0) {
              return const _InvalidCourseClassIdScreen();
            }
            return BlocProvider<CourseClassCubit>(
              create: (context) => CourseClassCubit(
                context.read<AcademicRepository>(),
              )..loadDetail(courseClassId),
              child: CourseClassDetailScreen(courseClassId: courseClassId),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.subjectCatalog,
          builder: (context, state) {
            return BlocProvider<SubjectCatalogCubit>(
              create: (context) => SubjectCatalogCubit(
                context.read<AcademicRepository>(),
              )..loadSubjects(),
              child: const SubjectCatalogScreen(),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutes.subjectCatalog}/:subjectId/topics',
          builder: (context, state) {
            final subjectId =
                int.tryParse(state.pathParameters['subjectId'] ?? '');
            if (subjectId == null || subjectId <= 0) {
              return const _InvalidSubjectIdScreen();
            }
            final subject = state.extra is SubjectCatalogItem
                ? state.extra! as SubjectCatalogItem
                : null;
            return BlocProvider<SubjectCatalogCubit>(
              create: (context) => SubjectCatalogCubit(
                context.read<AcademicRepository>(),
              )..loadTopics(subjectId, canManage: false),
              child: SubjectTopicsScreen(
                subjectId: subjectId,
                canManage: false,
                subject: subject,
              ),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutes.subjectCatalog}/:subjectId/topics/manage',
          builder: (context, state) {
            final subjectId =
                int.tryParse(state.pathParameters['subjectId'] ?? '');
            if (subjectId == null || subjectId <= 0) {
              return const _InvalidSubjectIdScreen();
            }
            final subject = state.extra is SubjectCatalogItem
                ? state.extra! as SubjectCatalogItem
                : null;
            return BlocProvider<SubjectCatalogCubit>(
              create: (context) => SubjectCatalogCubit(
                context.read<AcademicRepository>(),
              )..loadTopics(subjectId, canManage: true),
              child: SubjectTopicsScreen(
                subjectId: subjectId,
                canManage: true,
                subject: subject,
              ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.practiceCatalog,
          builder: (context, state) {
            return BlocProvider<QuestionInteractionCubit>(
              create: (context) => QuestionInteractionCubit(
                context.read<QuestionInteractionRepository>(),
              )..loadCatalog(),
              child: const PracticeCatalogScreen(),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutes.practiceCatalog}/:sessionId',
          builder: (context, state) {
            final sessionId =
                int.tryParse(state.pathParameters['sessionId'] ?? '');
            if (sessionId == null || sessionId <= 0) {
              return const _InvalidSessionIdScreen();
            }
            return BlocProvider<QuestionInteractionCubit>(
              create: (context) => QuestionInteractionCubit(
                context.read<QuestionInteractionRepository>(),
              )..loadSession(sessionId),
              child: PracticeSessionScreen(sessionId: sessionId),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.exams,
          builder: (context, state) {
            return BlocProvider<ExamCubit>(
              create: (context) => ExamCubit(
                context.read<ExamRepository>(),
                context.read<AcademicRepository>(),
              )..loadExams(),
              child: const ExamListScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.generateExam,
          builder: (context, state) {
            return BlocProvider<ExamCubit>(
              create: (context) => ExamCubit(
                context.read<ExamRepository>(),
                context.read<AcademicRepository>(),
              )..prepareGenerator(),
              child: const GenerateExamScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.exportQuestionBank,
          builder: (context, state) {
            return BlocProvider<ExamCubit>(
              create: (context) => ExamCubit(
                context.read<ExamRepository>(),
                context.read<AcademicRepository>(),
              )..prepareGenerator(),
              child: const QuestionBankExportScreen(),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutes.exams}/:examId',
          builder: (context, state) {
            final examId = int.tryParse(state.pathParameters['examId'] ?? '');
            if (examId == null || examId <= 0) {
              return const _InvalidExamIdScreen();
            }
            return BlocProvider<ExamCubit>(
              create: (context) => ExamCubit(
                context.read<ExamRepository>(),
                context.read<AcademicRepository>(),
              )..loadDetail(examId),
              child: ExamDetailScreen(examId: examId),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.gamification,
          builder: (context, state) {
            final role = _authCubit.state.session?.role ?? '';
            return BlocProvider<GamificationCubit>(
              create: (context) => GamificationCubit(
                context.read<GamificationRepository>(),
                context.read<AcademicRepository>(),
                context.read<SubmissionRepository>(),
                role: role,
              )..loadDashboard(),
              child: const GamificationScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.badges,
          builder: (context, state) {
            final isAdmin =
                _authCubit.state.session?.role.toUpperCase() == 'ADMIN';
            return BlocProvider<BadgeCubit>(
              create: (context) => BadgeCubit(
                context.read<BadgeRepository>(),
                context.read<AcademicRepository>(),
                isAdmin: isAdmin,
              )..load(),
              child: BadgeScreen(isAdmin: isAdmin),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.notificationSettings,
          builder: (context, state) {
            return BlocProvider<NotificationCubit>(
              create: (context) => NotificationCubit(
                context.read<NotificationRepository>(),
                userId: _authCubit.state.session?.userId ?? 0,
              )..loadSettings(),
              child: const NotificationSettingsScreen(),
            );
          },
        ),
      ],
    );
  }

  final AuthCubit _authCubit;
  final PushNotificationService _pushNotificationService;
  late final GoRouterRefreshStream _refreshStream;
  late final GoRouter router;

  String? _redirect(BuildContext context, GoRouterState routerState) {
    final authState = _authCubit.state;
    final location = routerState.matchedLocation;
    final isSplash = location == AppRoutes.splash;
    final isLogin = location == AppRoutes.login;
    final isChangingPassword = location == AppRoutes.changePassword;

    if (authState.sessionStatus == AuthSessionStatus.initial ||
        authState.sessionStatus == AuthSessionStatus.checking) {
      return isSplash ? null : AppRoutes.splash;
    }

    if (!authState.isAuthenticated) {
      return isLogin ? null : AppRoutes.login;
    }

    if (authState.requiresPasswordChange) {
      return isChangingPassword ? null : AppRoutes.changePassword;
    }

    if (isSplash || isLogin) {
      return AppRoutes.home;
    }
    return null;
  }

  void dispose() {
    router.dispose();
    _refreshStream.dispose();
  }
}

class _InvalidUserIdScreen extends StatelessWidget {
  const _InvalidUserIdScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('ID người dùng không hợp lệ.')),
    );
  }
}

class _InvalidPostIdScreen extends StatelessWidget {
  const _InvalidPostIdScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('ID bài viết không hợp lệ.')),
    );
  }
}

class _InvalidSessionIdScreen extends StatelessWidget {
  const _InvalidSessionIdScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('ID phiên đề xuất không hợp lệ.')),
    );
  }
}

class _InvalidQuestionIdScreen extends StatelessWidget {
  const _InvalidQuestionIdScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('ID câu hỏi không hợp lệ.')),
    );
  }
}

class _InvalidCourseClassIdScreen extends StatelessWidget {
  const _InvalidCourseClassIdScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('ID lớp học phần không hợp lệ.')),
    );
  }
}

class _InvalidSubjectIdScreen extends StatelessWidget {
  const _InvalidSubjectIdScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('ID môn học không hợp lệ.')),
    );
  }
}

class _InvalidExamIdScreen extends StatelessWidget {
  const _InvalidExamIdScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('ID đề thi không hợp lệ.')),
    );
  }
}

class _InvalidConversationIdScreen extends StatelessWidget {
  const _InvalidConversationIdScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('ID cuộc trò chuyện không hợp lệ.')),
    );
  }
}

class _InvalidReportTargetScreen extends StatelessWidget {
  const _InvalidReportTargetScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Đối tượng báo cáo không hợp lệ.')),
    );
  }
}
