import 'package:equatable/equatable.dart';

enum HomeTab { home, friends, notifications, menu }

class HomeState extends Equatable {
  const HomeState({this.selectedTab = HomeTab.home});

  final HomeTab selectedTab;

  HomeState copyWith({HomeTab? selectedTab}) {
    return HomeState(selectedTab: selectedTab ?? this.selectedTab);
  }

  @override
  List<Object> get props => <Object>[selectedTab];
}
