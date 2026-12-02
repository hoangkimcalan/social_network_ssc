import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../../academic_management/repository/academic_repository.dart';
import '../model/badge_models.dart';
import '../repository/badge_repository.dart';
import 'badge_state.dart';

class BadgeCubit extends Cubit<BadgeState> {
  BadgeCubit(
    this._repository,
    this._academicRepository, {
    required this.isAdmin,
  }) : super(const BadgeState());

  final BadgeRepository _repository;
  final AcademicRepository _academicRepository;
  final bool isAdmin;

  Future<void> load() async {
    emit(state.copyWith(
      status: BadgeStatus.loading,
      action: BadgeAction.refresh,
      actionStatus: BadgeActionStatus.loading,
      clearMessage: true,
    ));
    try {
      final catalog = await _repository.getCatalog(admin: isAdmin);
      final mine = await _repository.getMyBadges();
      final subjects =
          isAdmin ? await _academicRepository.getSubjects() : state.subjects;
      emit(state.copyWith(
        status: catalog.isEmpty && mine.isEmpty
            ? BadgeStatus.empty
            : BadgeStatus.success,
        actionStatus: BadgeActionStatus.success,
        catalog: catalog,
        mine: mine,
        subjects: subjects,
      ));
    } on ApiException catch (error) {
      _failure(BadgeAction.refresh, error.message);
    } on Object {
      _failure(BadgeAction.refresh, 'Không thể tải danh sách huy hiệu.');
    }
  }

  Future<void> save({int? badgeId, required SaveBadgeRequest request}) async {
    if (!isAdmin) {
      _failure(BadgeAction.save, 'Bạn không có quyền quản lý huy hiệu.',
          keepContent: true);
      return;
    }
    if (request.name.trim().isEmpty || request.name.trim().length > 100) {
      _failure(
        BadgeAction.save,
        'Tên huy hiệu phải từ 1 đến 100 ký tự.',
        keepContent: true,
      );
      return;
    }
    if (request.description.trim().length > 500) {
      _failure(
        BadgeAction.save,
        'Mô tả huy hiệu không vượt quá 500 ký tự.',
        keepContent: true,
      );
      return;
    }
    await _run(BadgeAction.save, () async {
      final saved = badgeId == null
          ? await _repository.createBadge(request)
          : await _repository.updateBadge(badgeId, request);
      final catalog = <BadgeDefinition>[
        saved,
        ...state.catalog.where((item) => item.id != saved.id),
      ];
      emit(state.copyWith(
        status: BadgeStatus.success,
        action: BadgeAction.save,
        actionStatus: BadgeActionStatus.success,
        catalog: catalog,
        message:
            badgeId == null ? 'Đã tạo huy hiệu mới.' : 'Đã cập nhật huy hiệu.',
      ));
    });
  }

  Future<void> deactivate(int badgeId) async {
    await _run(BadgeAction.deactivate, () async {
      await _repository.deactivateBadge(badgeId);
      emit(state.copyWith(
        action: BadgeAction.deactivate,
        actionStatus: BadgeActionStatus.success,
        catalog: state.catalog.where((item) => item.id != badgeId).toList(),
        message: 'Đã vô hiệu hóa huy hiệu.',
      ));
    });
  }

  Future<void> searchAccounts({
    required int badgeId,
    required bool holders,
    String query = '',
    bool loadMore = false,
  }) async {
    if (loadMore && (!state.accountsHasNext || _busy)) return;
    await _run(BadgeAction.searchAccounts, () async {
      final page = await _repository.searchAccounts(
        badgeId: badgeId,
        holders: holders,
        query: query,
        after: loadMore ? state.accountsAfter : null,
      );
      emit(state.copyWith(
        action: BadgeAction.searchAccounts,
        actionStatus: BadgeActionStatus.success,
        accounts: loadMore
            ? <BadgeAccount>[
                ...state.accounts,
                ...page.items.where((item) => state.accounts
                    .every((current) => current.userId != item.userId)),
              ]
            : page.items,
        accountsHasNext: page.hasNext,
        accountsAfter: page.after,
        accountsAreHolders: holders,
        accountQuery: query,
        clearAccountsAfter: !loadMore && page.after == null,
      ));
    });
  }

  Future<void> grant({
    required int badgeId,
    required List<int> userIds,
    String? reason,
  }) async {
    if (userIds.isEmpty || userIds.length > 100) {
      _failure(BadgeAction.grant, 'Hãy chọn từ 1 đến 100 tài khoản.',
          keepContent: true);
      return;
    }
    await _run(BadgeAction.grant, () async {
      await _repository.grantBadge(
        badgeId: badgeId,
        userIds: userIds,
        reason: reason,
      );
      _success(BadgeAction.grant, 'Đã cấp huy hiệu cho tài khoản đã chọn.');
    });
  }

  Future<void> revoke({
    required int badgeId,
    required List<int> userIds,
  }) async {
    if (userIds.isEmpty || userIds.length > 100) {
      _failure(BadgeAction.revoke, 'Hãy chọn từ 1 đến 100 tài khoản.',
          keepContent: true);
      return;
    }
    await _run(BadgeAction.revoke, () async {
      await _repository.revokeBadge(badgeId: badgeId, userIds: userIds);
      _success(
          BadgeAction.revoke, 'Đã thu hồi huy hiệu của tài khoản đã chọn.');
    });
  }

  bool get _busy => state.actionStatus == BadgeActionStatus.loading;

  Future<void> _run(
      BadgeAction action, Future<void> Function() operation) async {
    if (_busy) return;
    emit(state.copyWith(
      action: action,
      actionStatus: BadgeActionStatus.loading,
      clearMessage: true,
    ));
    try {
      await operation();
    } on ApiException catch (error) {
      _failure(action, error.message, keepContent: true);
    } on Object {
      _failure(action, 'Không thể thực hiện thao tác. Vui lòng thử lại.',
          keepContent: true);
    }
  }

  void _success(BadgeAction action, String message) => emit(state.copyWith(
        action: action,
        actionStatus: BadgeActionStatus.success,
        message: message,
      ));

  void _failure(
    BadgeAction action,
    String message, {
    bool keepContent = false,
  }) =>
      emit(state.copyWith(
        status: keepContent ? state.status : BadgeStatus.failure,
        action: action,
        actionStatus: BadgeActionStatus.failure,
        message: message,
      ));

  void consumeAction() => emit(state.copyWith(
        action: BadgeAction.none,
        actionStatus: BadgeActionStatus.idle,
        clearMessage: true,
      ));
}
