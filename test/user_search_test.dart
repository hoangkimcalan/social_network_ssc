import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/core/constants/api_client.dart';
import 'package:socialnetwork/core/constants/api_paths.dart';
import 'package:socialnetwork/core/utilities/token_storage.dart';
import 'package:socialnetwork/modules/profile/cubit/user_search_cubit.dart';
import 'package:socialnetwork/modules/profile/cubit/user_search_state.dart';
import 'package:socialnetwork/modules/profile/model/user_search_models.dart';
import 'package:socialnetwork/modules/profile/repository/user_repository.dart';

void main() {
  test('parses only user results and cursor pagination', () {
    final page = UserSearchPage.fromJson(<String, dynamic>{
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'type': 'USER',
          'user': <String, dynamic>{
            'user_id': 67,
            'full_name': 'Hoàng Kim Cả',
            'role': 'STUDENT',
            'student_lecturer_code': '20200069',
          },
        },
        <String, dynamic>{
          'type': 'POST',
          'post': <String, dynamic>{'post_id': 10},
        },
      ],
      'pagination': <String, dynamic>{
        'after': '67',
        'has_next': true,
      },
    });

    expect(page.items, hasLength(1));
    expect(page.items.single.userId, 67);
    expect(page.items.single.fullName, 'Hoàng Kim Cả');
    expect(page.items.single.roleLabel, 'Sinh viên');
    expect(page.nextAfter, 67);
    expect(page.hasNext, isTrue);
  });

  test('repository and cubit search by name or id through global search',
      () async {
    final tokenStorage = TokenStorage(const FlutterSecureStorage());
    final apiClient = _SearchApiClient(tokenStorage);
    final repository = UserRepository(apiClient);
    final cubit = UserSearchCubit(repository);
    addTearDown(cubit.close);
    addTearDown(apiClient.close);

    await cubit.searchImmediately('20200069');

    expect(apiClient.lastPath, ApiPaths.globalSearch);
    expect(apiClient.lastQuery, <String, dynamic>{
      'query': '20200069',
      'type': 'USER',
      'limit': 20,
    });
    expect(cubit.state.status, UserSearchStatus.success);
    expect(cubit.state.results.single.userId, 67);
  });
}

class _SearchApiClient extends ApiClient {
  _SearchApiClient(TokenStorage tokenStorage)
      : super(tokenStorage: tokenStorage);

  String? lastPath;
  Map<String, dynamic>? lastQuery;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) async {
    lastPath = path;
    lastQuery = queryParameters;
    return <String, dynamic>{
      'code': '1000',
      'message': 'SUCCESS',
      'data': <String, dynamic>{
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'type': 'USER',
            'user': <String, dynamic>{
              'user_id': 67,
              'full_name': 'Hoàng Kim Cả',
              'role': 'STUDENT',
              'student_lecturer_code': '20200069',
            },
          },
        ],
        'pagination': <String, dynamic>{'has_next': false},
      },
    };
  }
}
