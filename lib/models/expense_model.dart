class ExpenseModel {
  final String id;
  final String description;
  final num amount;
  final DateTime expenseDate;
  final String userId;
  final DateTime? createdAt;

  ExpenseModel({
    required this.id,
    required this.description,
    required this.amount,
    required this.expenseDate,
    required this.userId,
    this.createdAt,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: json['id'] ?? '',
      description: json['description'] ?? '',
      amount: json['amount'] ?? 0,
      expenseDate: json['expense_date'] != null
          ? DateTime.tryParse(json['expense_date']) ?? DateTime.now()
          : DateTime.now(),
      userId: json['user_id'] ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
    );
  }
}
