import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'weather_failure.dart';

/// GET con límite de tiempo. Devuelve 200 y 304; el resto son fallos.
Future<http.Response> getOrFail(
  http.Client client,
  Uri uri, {
  Map<String, String>? headers,
  Duration limit = const Duration(seconds: 9),
}) async {
  final http.Response r;
  try {
    r = await client.get(uri, headers: headers).timeout(limit);
  } on TimeoutException {
    throw WeatherFailure.timeout;
  } on SocketException {
    throw WeatherFailure.offline;
  } on http.ClientException {
    throw WeatherFailure.offline;
  } on IOException {
    throw WeatherFailure.service;
  }
  if (r.statusCode == 429) throw WeatherFailure.limited;
  if (r.statusCode != 200 && r.statusCode != 304) throw WeatherFailure.service;
  return r;
}
