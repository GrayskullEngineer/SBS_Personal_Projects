import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/budget_models.dart';

class LocalStore {
  static const _deviceIdKey = 'budget_planner_device_id';
  static const _budgetKey = 'budget_planner_budget';
  static const _transactionsKey = 'budget_planner_transactions';
  static const _chatKey = 'budget_planner_chat';

  Future<String> getDeviceId() async {
    final preferences = await SharedPreferences.getInstance();
    final existing = preferences.getString(_deviceIdKey);
    if (existing != null) {
      return existing;
    }
    final deviceId = const Uuid().v4();
    await preferences.setString(_deviceIdKey, deviceId);
    return deviceId;
  }

  Future<BudgetData> loadBudget() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_budgetKey);
    if (raw == null) {
      return const BudgetData(
        monthlyIncome: 5000,
        monthlyLimit: 3000,
        categoryLimits: {},
      );
    }
    return BudgetData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveBudget(BudgetData budget) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_budgetKey, jsonEncode(budget.toJson()));
  }

  Future<List<TransactionData>> loadTransactions() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_transactionsKey);
    if (raw == null) {
      return [];
    }
    final items = jsonDecode(raw) as List<dynamic>;
    return items
        .map((item) => TransactionData.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveTransactions(List<TransactionData> transactions) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _transactionsKey,
      jsonEncode(transactions.map((item) => item.toJson()).toList()),
    );
  }

  Future<List<ChatMessageData>> loadChat() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_chatKey);
    if (raw == null) {
      return [];
    }
    final items = jsonDecode(raw) as List<dynamic>;
    return items
        .map((item) => ChatMessageData.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveChat(List<ChatMessageData> messages) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _chatKey,
      jsonEncode(messages.map((item) => item.toJson()).toList()),
    );
  }
}
