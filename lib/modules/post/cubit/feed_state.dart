import 'package:equatable/equatable.dart';

import '../model/post_models.dart';

enum FeedStatus { initial, loading, success, failure }

class FeedState extends Equatable {
  const FeedState({
    this.status = FeedStatus.initial,
    this.posts = const <SocialPost>[],
    this.hasNext = false,
    this.isLoadingMore = false,
    this.after,
    this.message,
  });

  final FeedStatus status;
  final List<SocialPost> posts;
  final bool hasNext;
  final bool isLoadingMore;
  final String? after;
  final String? message;

  FeedState copyWith({
    FeedStatus? status,
    List<SocialPost>? posts,
    bool? hasNext,
    bool? isLoadingMore,
    String? after,
    String? message,
    bool clearMessage = false,
  }) {
    return FeedState(
      status: status ?? this.status,
      posts: posts ?? this.posts,
      hasNext: hasNext ?? this.hasNext,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      after: after ?? this.after,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[status, posts, hasNext, isLoadingMore, after, message];
}
