import 'package:equatable/equatable.dart';

import '../model/post_models.dart';

enum ProfilePostsStatus { initial, loading, success, empty, failure }

class ProfilePostsState extends Equatable {
  const ProfilePostsState({
    this.status = ProfilePostsStatus.initial,
    this.posts = const <SocialPost>[],
    this.hasNext = false,
    this.isLoadingMore = false,
    this.after,
    this.busyPostId,
    this.message,
    this.actionSucceeded = false,
  });

  final ProfilePostsStatus status;
  final List<SocialPost> posts;
  final bool hasNext;
  final bool isLoadingMore;
  final String? after;
  final int? busyPostId;
  final String? message;
  final bool actionSucceeded;

  ProfilePostsState copyWith({
    ProfilePostsStatus? status,
    List<SocialPost>? posts,
    bool? hasNext,
    bool? isLoadingMore,
    String? after,
    int? busyPostId,
    String? message,
    bool? actionSucceeded,
    bool clearAfter = false,
    bool clearBusyPost = false,
    bool clearMessage = false,
  }) {
    return ProfilePostsState(
      status: status ?? this.status,
      posts: posts ?? this.posts,
      hasNext: hasNext ?? this.hasNext,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      after: clearAfter ? null : after ?? this.after,
      busyPostId: clearBusyPost ? null : busyPostId ?? this.busyPostId,
      message: clearMessage ? null : message ?? this.message,
      actionSucceeded: actionSucceeded ?? this.actionSucceeded,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        posts,
        hasNext,
        isLoadingMore,
        after,
        busyPostId,
        message,
        actionSucceeded,
      ];
}
