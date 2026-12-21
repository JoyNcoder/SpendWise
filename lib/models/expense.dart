class Expense {
  final int? id;
  final int amountTaka;
  final String category;
  final DateTime createdAt;
  final String dayKey;
  final bool isTest;

  const Expense({
    this.id,
    required this.amountTaka,
    required this.category,
    required this.createdAt,
    required this.dayKey,
    this.isTest = false,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'amount_taka': amountTaka,
    'category': category,
    'created_at': createdAt.millisecondsSinceEpoch,
    'day_key': dayKey,
    'is_test': isTest ? 1 : 0,
  };

  factory Expense.fromMap(Map<String, Object?> m) => Expense(
    id: m['id'] as int?,
    amountTaka: m['amount_taka'] as int,
    category: m['category'] as String,
    createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
    dayKey: m['day_key'] as String,
    isTest: (m['is_test'] as int) == 1,
  );
}