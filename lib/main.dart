import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/constants/api_client.dart';
import 'core/utilities/token_storage.dart';
import 'modules/academic_management/repository/academic_repository.dart';
import 'modules/ai_integration/repository/ai_repository.dart';
import 'modules/auth/cubit/auth_cubit.dart';
import 'modules/auth/repository/auth_repository.dart';
import 'modules/badge/repository/badge_repository.dart';
import 'modules/chat/repository/chat_repository.dart';
import 'modules/exam/repository/exam_repository.dart';
import 'modules/friendship/repository/friendship_repository.dart';
import 'modules/gamification/repository/gamification_repository.dart';
import 'modules/lecture_video/repository/lecture_video_repository.dart';
import 'modules/notification/repository/notification_repository.dart';
import 'modules/notification/repository/push_notification_service.dart';
import 'modules/profile/repository/user_repository.dart';
import 'modules/post/repository/post_repository.dart';
import 'modules/question_interaction/repository/question_interaction_repository.dart';
import 'modules/question_review/repository/question_review_repository.dart';
import 'modules/question_submission/repository/submission_repository.dart';
import 'modules/relationship/repository/relationship_repository.dart';
import 'modules/report/repository/report_repository.dart';
import 'modules/search/repository/search_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final firebaseEnabled = await _initializeFirebase();
  if (firebaseEnabled) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  const secureStorage = FlutterSecureStorage();
  final tokenStorage = TokenStorage(secureStorage);
  final apiClient = ApiClient(tokenStorage: tokenStorage);
  final authRepository = AuthRepository(
    apiClient: apiClient,
    tokenStorage: tokenStorage,
  );
  final userRepository = UserRepository(apiClient);
  final submissionRepository = SubmissionRepository(apiClient);
  final questionReviewRepository = QuestionReviewRepository(apiClient);
  final aiRepository = AiRepository(apiClient);
  final academicRepository = AcademicRepository(apiClient);
  final questionInteractionRepository =
      QuestionInteractionRepository(apiClient);
  final examRepository = ExamRepository(apiClient);
  final gamificationRepository = GamificationRepository(apiClient);
  final badgeRepository = BadgeRepository(apiClient);
  final preferences = await SharedPreferences.getInstance();
  final postRepository = PostRepository(apiClient, preferences);
  final lectureVideoRepository = LectureVideoRepository(apiClient);
  final friendshipRepository = FriendshipRepository(apiClient);
  final relationshipRepository = RelationshipRepository(apiClient);
  final chatRepository = ChatRepository(apiClient, tokenStorage);
  final notificationRepository = NotificationRepository(apiClient, preferences);
  final searchRepository = SearchRepository(apiClient);
  final reportRepository = ReportRepository(apiClient);
  final pushNotificationService = PushNotificationService(
    notificationRepository: notificationRepository,
    enabled: firebaseEnabled,
  );
  if (firebaseEnabled) {
    try {
      await pushNotificationService.initialize();
    } on Object {
      // Firebase setup must not prevent REST-only use of the application.
    }
  }
  final authCubit = AuthCubit(
    authRepository,
    onSessionStarted: (session) =>
        pushNotificationService.activateSession(session.userId),
    onSessionEnded: () async {
      await pushNotificationService.deactivateSession();
      await chatRepository.disconnectRealtime();
      await notificationRepository.clearSession();
      await postRepository.clearCachedFeeds();
    },
  );

  runApp(
    MultiRepositoryProvider(
      providers: <RepositoryProvider<Object>>[
        RepositoryProvider<AuthRepository>.value(value: authRepository),
        RepositoryProvider<UserRepository>.value(value: userRepository),
        RepositoryProvider<SubmissionRepository>.value(
          value: submissionRepository,
        ),
        RepositoryProvider<QuestionReviewRepository>.value(
          value: questionReviewRepository,
        ),
        RepositoryProvider<AiRepository>.value(value: aiRepository),
        RepositoryProvider<AcademicRepository>.value(
          value: academicRepository,
        ),
        RepositoryProvider<QuestionInteractionRepository>.value(
          value: questionInteractionRepository,
        ),
        RepositoryProvider<ExamRepository>.value(value: examRepository),
        RepositoryProvider<GamificationRepository>.value(
          value: gamificationRepository,
        ),
        RepositoryProvider<BadgeRepository>.value(value: badgeRepository),
        RepositoryProvider<PostRepository>.value(value: postRepository),
        RepositoryProvider<LectureVideoRepository>.value(
          value: lectureVideoRepository,
        ),
        RepositoryProvider<FriendshipRepository>.value(
          value: friendshipRepository,
        ),
        RepositoryProvider<RelationshipRepository>.value(
          value: relationshipRepository,
        ),
        RepositoryProvider<ChatRepository>.value(value: chatRepository),
        RepositoryProvider<NotificationRepository>.value(
          value: notificationRepository,
        ),
        RepositoryProvider<SearchRepository>.value(value: searchRepository),
        RepositoryProvider<ReportRepository>.value(value: reportRepository),
        RepositoryProvider<PushNotificationService>.value(
          value: pushNotificationService,
        ),
      ],
      child: BlocProvider<AuthCubit>.value(
        value: authCubit,
        child: SocialNetworkApp(
          authCubit: authCubit,
          pushNotificationService: pushNotificationService,
        ),
      ),
    ),
  );

  unawaited(authCubit.restoreSession());
}

Future<bool> _initializeFirebase() async {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    return false;
  }
  try {
    await Firebase.initializeApp();
    return true;
  } on Object {
    return false;
  }
}
