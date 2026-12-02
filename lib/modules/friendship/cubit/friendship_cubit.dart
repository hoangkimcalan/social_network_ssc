import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../repository/friendship_repository.dart';
import 'friendship_state.dart';

class FriendshipCubit extends Cubit<FriendshipState> {
  FriendshipCubit(this._repository) : super(const FriendshipState());

  final FriendshipRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(status: FriendshipStatus.loading, clearMessage: true));
    try {
      final values = await Future.wait(<Future<dynamic>>[
        _repository.getFriends(),
        _repository.getReceivedRequests(),
        _repository.getSentRequests(),
      ]);
      emit(FriendshipState(
        status: FriendshipStatus.success,
        friends: values[0],
        received: values[1],
        sent: values[2],
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        status: FriendshipStatus.failure,
        message: error.message,
      ));
    } on Object {
      emit(state.copyWith(
        status: FriendshipStatus.failure,
        message: 'Không thể tải danh sách bạn bè.',
      ));
    }
  }

  Future<void> accept(int userId) => _run(
        userId,
        () => _repository.accept(userId),
        'Đã chấp nhận lời mời kết bạn.',
      );

  Future<void> decline(int userId) => _run(
        userId,
        () => _repository.decline(userId),
        'Đã từ chối lời mời kết bạn.',
      );

  Future<void> cancel(int userId) => _run(
        userId,
        () => _repository.cancel(userId),
        'Đã rút lời mời kết bạn.',
      );

  Future<void> unfriend(int userId) => _run(
        userId,
        () => _repository.unfriend(userId),
        'Đã hủy kết bạn.',
      );

  Future<void> _run(
    int userId,
    Future<void> Function() request,
    String success,
  ) async {
    if (state.busyUserId != null) return;
    emit(state.copyWith(busyUserId: userId, clearMessage: true));
    try {
      await request();
      await load();
      emit(state.copyWith(message: success, clearBusy: true));
    } on ApiException catch (error) {
      emit(state.copyWith(message: error.message, clearBusy: true));
    } on Object {
      emit(state.copyWith(
        message: 'Không thể cập nhật quan hệ bạn bè.',
        clearBusy: true,
      ));
    }
  }

  void consumeMessage() => emit(state.copyWith(clearMessage: true));
}
