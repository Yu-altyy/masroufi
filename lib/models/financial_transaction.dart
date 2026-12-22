abstract class FinancialTransaction {
  final int? id;
  final String title, category, notes;
  final int amountMinor;
  final DateTime date, createdAt;
  const FinancialTransaction({
    this.id,
    required this.title,
    required this.category,
    required this.amountMinor,
    required this.date,
    required this.createdAt,
    this.notes = '',
  });
  String get type;
  int get signedAmount;
  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'title': title,
    'category': category,
    'amount_minor': amountMinor,
    'date': date.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
    'notes': notes,
    'type': type,
  };
  factory FinancialTransaction.fromMap(Map<String, Object?> map) {
    return FinancialTransaction.create(
      id: map['id'] as int?,
      title: map['title'] as String,
      category: map['category'] as String,
      amountMinor: map['amount_minor'] as int,
      date: DateTime.parse(map['date'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
      notes: map['notes'] as String? ?? '',
      type: map['type'] as String,
    );
  }
  factory FinancialTransaction.create({
    int? id,
    required String title,
    required String category,
    required int amountMinor,
    required DateTime date,
    required DateTime createdAt,
    String notes = '',
    required String type,
  }) {
    if (amountMinor <= 0 || title.trim().isEmpty || category.isEmpty) {
      throw ArgumentError('Invalid transaction');
    }
    if (type == 'income') {
      return IncomeTransaction(
        id: id,
        title: title,
        category: category,
        amountMinor: amountMinor,
        date: date,
        createdAt: createdAt,
        notes: notes,
      );
    }
    if (type == 'expense') {
      return ExpenseTransaction(
        id: id,
        title: title,
        category: category,
        amountMinor: amountMinor,
        date: date,
        createdAt: createdAt,
        notes: notes,
      );
    }
    throw ArgumentError('Unknown transaction type');
  }
}

class IncomeTransaction extends FinancialTransaction {
  const IncomeTransaction({
    super.id,
    required super.title,
    required super.category,
    required super.amountMinor,
    required super.date,
    required super.createdAt,
    super.notes,
  });
  @override
  String get type => 'income';
  @override
  int get signedAmount => amountMinor;
}

class ExpenseTransaction extends FinancialTransaction {
  const ExpenseTransaction({
    super.id,
    required super.title,
    required super.category,
    required super.amountMinor,
    required super.date,
    required super.createdAt,
    super.notes,
  });
  @override
  String get type => 'expense';
  @override
  int get signedAmount => -amountMinor;
}
