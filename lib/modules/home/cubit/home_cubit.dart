import 'package:flutter_bloc/flutter_bloc.dart';

import 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit() : super(const HomeState());

  void selectTab(HomeTab tab) {
    if (tab == state.selectedTab) {
      return;
    }
    emit(state.copyWith(selectedTab: tab));
  }
}
