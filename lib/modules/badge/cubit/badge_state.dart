import 'package:equatable/equatable.dart';

import '../../academic_management/model/academic_models.dart';
import '../model/badge_models.dart';

enum BadgeStatus { initial, loading, success, empty, failure }

enum BadgeAction {
  none,
  refresh,
  save,
  deactivate,
  searchAccounts,
  grant,
  revoke,
}

enum BadgeActionStatus { idle, loading, success, failure }

class BadgeState extends Equatable {
  const BadgeState({
    this.status = BadgeStatus.initial,
    this.action = BadgeAction.none,
    this.actionStatus = BadgeActionStatus.idle,
    this.catalog = const <BadgeDefinition>[],
    this.mine = const <EarnedBadge>[],
    this.subjects = const <SubjectCatalogItem>[],
    this.accounts = const <BadgeAccount>[],
    this.accountsHasNext = false,
    this.accountsAfter,
    this.accountsAreHolders = false,
    this.accountQuery = '',
    this.message,
  });

  final BadgeStatus status;
  final BadgeAction action;
  final BadgeActionStatus actionStatus;
  final List<BadgeDefinition> catalog;
  final List<EarnedBadge> mine;
  final List<SubjectCatalogItem> subjects;
  final List<BadgeAccount> accounts;
  final bool accountsHasNext;
  final int? accountsAfter;
  final bool accountsAreHolders;
  final String accountQuery;
  final String? message;

  BadgeState copyWith({
    BadgeStatus? status,
    BadgeAction? action,
    BadgeActionStatus? actionStatus,
    List<BadgeDefinition>? catalog,
    List<EarnedBadge>? mine,
    List<SubjectCatalogItem>? subjects,
    List<BadgeAccount>? accounts,
    bool? accountsHasNext,
    int? accountsAfter,
    bool? accountsAreHolders,
    String? accountQuery,
    String? message,
    bool clearMessage = false,
    bool clearAccountsAfter = false,
  }) =>
      BadgeState(
        status: status ?? this.status,
        action: action ?? this.action,
        actionStatus: actionStatus ?? this.actionStatus,
        catalog: catalog ?? this.catalog,
        mine: mine ?? this.mine,
        subjects: subjects ?? this.subjects,
        accounts: accounts ?? this.accounts,
        accountsHasNext: accountsHasNext ?? this.accountsHasNext,
        accountsAfter:
            clearAccountsAfter ? null : accountsAfter ?? this.accountsAfter,
        accountsAreHolders: accountsAreHolders ?? this.accountsAreHolders,
        accountQuery: accountQuery ?? this.accountQuery,
        message: clearMessage ? null : message ?? this.message,
      );

  @override
  List<Object?> get props => <Object?>[
        status,
        action,
        actionStatus,
        catalog,
        mine,
        subjects,
        accounts,
        accountsHasNext,
        accountsAfter,
        accountsAreHolders,
        accountQuery,
        message,
      ];
}
