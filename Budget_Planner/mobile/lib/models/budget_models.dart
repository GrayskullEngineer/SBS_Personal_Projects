class BudgetData {
  const BudgetData({
    required this.monthlyIncome,
    required this.monthlyLimit,
    required this.categoryLimits,
  });

  final double monthlyIncome;
  final double monthlyLimit;
  final Map<String, double> categoryLimits;

  factory BudgetData.fromJson(Map<String, dynamic> json) {
    final rawLimits = json['category_limits'] as Map<String, dynamic>? ?? {};
    return BudgetData(
      monthlyIncome: (json['monthly_income'] as num).toDouble(),
      monthlyLimit: (json['monthly_limit'] as num).toDouble(),
      categoryLimits: rawLimits.map(
        (key, value) => MapEntry(key, (value as num).toDouble()),
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'monthly_income': monthlyIncome,
    'monthly_limit': monthlyLimit,
    'category_limits': categoryLimits,
  };
}

class TransactionData {
  const TransactionData({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.isExpense,
    required this.occurredAt,
  });

  final String id;
  final String title;
  final double amount;
  final String category;
  final bool isExpense;
  final DateTime occurredAt;

  factory TransactionData.fromJson(Map<String, dynamic> json) {
    return TransactionData(
      id: json['id'] as String,
      title: json['title'] as String,
      amount: (json['amount'] as num).toDouble(),
      category: json['category'] as String,
      isExpense: json['is_expense'] as bool,
      occurredAt: DateTime.parse(json['occurred_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'category': category,
    'is_expense': isExpense,
    'occurred_at': occurredAt.toIso8601String(),
  };
}

class ChatMessageData {
  const ChatMessageData({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String role;
  final String content;
  final DateTime createdAt;

  factory ChatMessageData.fromJson(Map<String, dynamic> json) {
    return ChatMessageData(
      id: json['id'] as String,
      role: json['role'] as String,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'role': role,
    'content': content,
    'created_at': createdAt.toIso8601String(),
  };
}
