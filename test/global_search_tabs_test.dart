import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/modules/search/cubit/search_cubit.dart';
import 'package:socialnetwork/modules/search/model/search_models.dart';
import 'package:socialnetwork/modules/search/repository/search_repository.dart';
import 'package:socialnetwork/modules/search/screen/global_search_screen.dart';

void main() {
  testWidgets('shows tabs while typing and searches the selected entity type',
      (tester) async {
    final repository = _SearchRepository();
    final cubit = SearchCubit(repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<SearchCubit>.value(
          value: cubit,
          child: const GlobalSearchScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Người dùng'), findsNothing);
    expect(find.text('Bài viết'), findsNothing);

    await tester.enterText(find.byType(TextField), 'flutter');
    await tester.pump();

    expect(find.text('Người dùng'), findsOneWidget);
    expect(find.text('Bài viết'), findsOneWidget);
    expect(repository.searchedTypes, isEmpty);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(repository.searchedTypes, <SearchEntityType>[SearchEntityType.user]);

    await tester.tap(find.text('Bài viết'));
    await tester.pumpAndSettle();

    expect(
      repository.searchedTypes,
      <SearchEntityType>[SearchEntityType.user, SearchEntityType.post],
    );
    expect(repository.recordedQueries, isEmpty);
  });
}

class _SearchRepository implements SearchRepository {
  final List<SearchEntityType> searchedTypes = <SearchEntityType>[];
  final List<String> recordedQueries = <String>[];

  @override
  Future<GlobalSearchPage> search({
    required String query,
    SearchEntityType type = SearchEntityType.all,
    int? after,
    int limit = 20,
  }) async {
    searchedTypes.add(type);
    return const GlobalSearchPage(
      items: <GlobalSearchItem>[],
      hasNext: false,
      totalHits: 0,
    );
  }

  @override
  Future<SearchSuggestions> getSuggestions() async {
    return const SearchSuggestions(
      saved: <SavedSearch>[],
      trending: <String>[],
    );
  }

  @override
  Future<void> recordSearch(String query) async {
    recordedQueries.add(query);
  }

  @override
  Future<void> deleteSavedSearch(int id) async {}
}
