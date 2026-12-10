enum TransactionType { income, expense }

class FinanceTransaction {
  factory FinanceTransaction.fromJson(Map<String, dynamic> json) =>
      FinanceTransaction(
        id: json['id'].toString(),
        type: TransactionType.values.byName(json['type'] as String),
        amountCents: json['amount_cents'] as int,
        category: json['category'] as String,
        description: json['description'] as String,
        date: DateTime.parse(json['transaction_date'] as String),
      );
  const FinanceTransaction({
    required this.id,
    required this.type,
    required this.amountCents,
    required this.category,
    required this.description,
    required this.date,
  });
  final String id;
  final TransactionType type;
  final int amountCents;
  final String category;
  final String description;
  final DateTime date;
  bool get isIncome => type == TransactionType.income;
}
