import 'package:dio/browser.dart';
import 'package:dio/dio.dart';

void configureDioCookies(Dio dio) {
  dio.httpClientAdapter = BrowserHttpClientAdapter()..withCredentials = true;
}
