import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/budget_models.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl =
          baseUrl ??
          const String.fromEnvironment(
            'API_BASE_URL',
            defaultValue: 'http://localhost:8000',
          );

  final http.Client _client;
  final String _baseUrl;

  Future<BudgetData?> fetchBudget(String deviceId) async {
    final response = await _get(
      '/api/budgets/$deviceId',
      allowedStatusCodes: const {404},
    );
    if (response.statusCode == 404) {
      return null;
    }
    return BudgetData.fromJson(_decode(response));
  }

  Future<void> saveBudget(String deviceId, BudgetData budget) async {
    final body = {'device_id': deviceId, ...budget.toJson()};
    await _post('/api/budgets', body);
  }

  Future<List<TransactionData>> fetchTransactions(String deviceId) async {
    final response = await _get(
      '/api/transactions',
      query: {'device_id': deviceId},
    );
    final data = _decode(response) as List<dynamic>;
    return data
        .map((item) => TransactionData.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveTransaction(
    String deviceId,
    TransactionData transaction,
  ) async {
    await _post('/api/transactions', {
      'device_id': deviceId,
      ...transaction.toJson(),
    });
  }

  Future<void> deleteTransaction(String deviceId, String transactionId) async {
    try {
      final response = await _client.delete(
        Uri.parse(
          '$_baseUrl/api/transactions/$transactionId'
          '?device_id=$deviceId',
        ),
      );
      _check(response);
    } on http.ClientException catch (error) {
      throw ApiException('Unable to reach the server: ${error.message}');
    }
  }

  Future<List<ChatMessageData>> fetchChat(String deviceId) async {
    final response = await _get('/api/chat', query: {'device_id': deviceId});
    final data = _decode(response) as List<dynamic>;
    return data
        .map((item) => ChatMessageData.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<ChatMessageData> sendChat(String deviceId, String message) async {
    final response = await _post('/api/chat', {
      'device_id': deviceId,
      'message': message,
    });
    final data = _decode(response) as Map<String, dynamic>;
    return ChatMessageData.fromJson(data['message'] as Map<String, dynamic>);
  }

  Future<http.Response> _get(
    String path, {
    Map<String, String>? query,
    Set<int> allowedStatusCodes = const {},
  }) async {
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    try {
      final response = await _client.get(uri);
      _check(response, allowedStatusCodes);
      return response;
    } on http.ClientException catch (error) {
      throw ApiException('Unable to reach the server: ${error.message}');
    }
  }

  Future<http.Response> _post(String path, Map<String, dynamic> body) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl$path'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      _check(response);
      return response;
    } on http.ClientException catch (error) {
      throw ApiException('Unable to reach the server: ${error.message}');
    }
  }

  void _check(
    http.Response response, [
    Set<int> allowedStatusCodes = const {},
  ]) {
    if (response.statusCode >= 200 && response.statusCode < 300 ||
        allowedStatusCodes.contains(response.statusCode)) {
      return;
    }
    String detail = response.reasonPhrase ?? 'Request failed';
    try {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      detail = body['detail'] as String? ?? detail;
    } on FormatException {
      // Keep the HTTP reason phrase when the response is not JSON.
    }
    throw ApiException(detail, statusCode: response.statusCode);
  }

  dynamic _decode(http.Response response) {
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw const ApiException('Server returned an invalid response');
    }
  }
}
