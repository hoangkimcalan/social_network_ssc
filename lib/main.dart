import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/constants/api_client.dart';
import 'core/utilities/token_storage.dart';
import 'modules/academic_management/repository/academic_repository.dart';
import 'modules/auth/cubit/auth_cubit.dart';
import 'modules/auth/repository/auth_repository.dart';
import 'modules/badge/repository/badge_repository.dart';
import 'modules/chat/repository/chat_repository.dart';
import 'modules/exam/repository/exam_repository.dart';
import 'modules/friendship/repository/friendship_repository.dart';
import 'modules/gamification/repository/gamification_repository.dart';
import 'modules/profile/repository/user_repository.dart';
import 'modules/post/repository/post_repository.dart';
import 'modules/question_interaction/repository/question_interaction_repository.dart';
import 'modules/question_review/repository/question_review_repository.dart';
import 'modules/question_submission/repository/submission_repository.dart';
import 'modules/relationship/repository/relationship_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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
  final academicRepository = AcademicRepository(apiClient);
  final questionInteractionRepository =
      QuestionInteractionRepository(apiClient);
  final examRepository = ExamRepository(apiClient);
  final gamificationRepository = GamificationRepository(apiClient);
  final badgeRepository = BadgeRepository(apiClient);
  final preferences = await SharedPreferences.getInstance();
  final postRepository = PostRepository(apiClient, preferences);
  final friendshipRepository = FriendshipRepository(apiClient);
  final relationshipRepository = RelationshipRepository(apiClient);
  final chatRepository = ChatRepository(apiClient, tokenStorage);
  final authCubit = AuthCubit(authRepository);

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
        RepositoryProvider<FriendshipRepository>.value(
          value: friendshipRepository,
        ),
        RepositoryProvider<RelationshipRepository>.value(
          value: relationshipRepository,
        ),
        RepositoryProvider<ChatRepository>.value(value: chatRepository),
      ],
      child: BlocProvider<AuthCubit>.value(
        value: authCubit,
        child: SocialNetworkApp(authCubit: authCubit),
      ),
    ),
  );

  unawaited(authCubit.restoreSession());
}
