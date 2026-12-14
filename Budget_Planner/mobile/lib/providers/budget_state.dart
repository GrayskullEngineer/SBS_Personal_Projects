import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/budget_models.dart';
import '../services/api_client.dart';
import '../services/local_store.dart';

class BudgetState extends ChangeNotifier {
  BudgetState({LocalStore? localStore, ApiClient? apiClient})
    : _localStore = localStore ?? LocalStore(),
      _apiClient = apiClient ?? ApiClient();

  final LocalStore _localStore;
  final ApiClient _apiClient;

  BudgetData _budget = const BudgetData(
    monthlyIncome: 5000,
    monthlyLimit: 3000,
    categoryLimits: {},
  );
  List<TransactionData> _transactions = [];
  List<ChatMessageData> _chat = [];
  String _deviceId = '';
  bool _isLoading = true;
  String? _error;

  BudgetData get budget => _budget;
  List<TransactionData> get transactions => _transactions;
  List<ChatMessageData> get chat => _chat;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> initialize() async {
    _deviceId = await _localStore.getDeviceId();
    _budget = await _localStore.loadBudget();
    _transactions = await _localStore.loadTransactions();
    _chat = await _localStore.loadChat();
    notifyListeners();
    await syncFromServer();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> syncFromServer() async {
    _error = null;
    try {
      final serverBudget = await _apiClient.fetchBudget(_deviceId);
      final serverTransactions = await _apiClient.fetchTransactions(_deviceId);
      final serverChat = await _apiClient.fetchChat(_deviceId);

      if (serverBudget != null) {
        _budget = serverBudget;
        await _localStore.saveBudget(_budget);
      }
      _transactions = serverTransactions;
      _chat = serverChat;
      await _localStore.saveTransactions(_transactions);
      await _localStore.saveChat(_chat);
    } on ApiException catch (error) {
      _error = error.message;
    }
    notifyListeners();
  }

  Future<void> updateBudget(BudgetData budget) async {
    _budget = budget;
    await _localStore.saveBudget(budget);
    notifyListeners();
    try {
      await _apiClient.saveBudget(_deviceId, budget);
    } on ApiException catch (error) {
      _error = error.message;
      notifyListeners();
    }
  }

  Future<void> addTransaction(TransactionData transaction) async {
    _transactions = [transaction, ..._transactions];
    await _localStore.saveTransactions(_transactions);
    notifyListeners();
    try {
      await _apiClient.saveTransaction(_deviceId, transaction);
    } on ApiException catch (error) {
      _error = error.message;
      notifyListeners();
    }
  }

  Future<void> deleteTransaction(String transactionId) async {
    _transactions = _transactions
        .where((transaction) => transaction.id != transactionId)
        .toList();
    await _localStore.saveTransactions(_transactions);
    notifyListeners();
    try {
      await _apiClient.deleteTransaction(_deviceId, transactionId);
    } on ApiException catch (error) {
      _error = error.message;
      notifyListeners();
    }
  }

  Future<void> sendChat(String message) async {
    final userMessage = ChatMessageData(
      id: const Uuid().v4(),
      role: 'user',
      content: message,
      createdAt: DateTime.now(),
    );
    _chat = [..._chat, userMessage];
    await _localStore.saveChat(_chat);
    notifyListeners();

    try {
      final assistantMessage = await _apiClient.sendChat(_deviceId, message);
      _chat = [..._chat, assistantMessage];
      await _localStore.saveChat(_chat);
    } on ApiException catch (error) {
      _error = error.message;
    }
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
