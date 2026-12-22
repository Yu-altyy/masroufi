class Budget {
  final int year, month, amountMinor;
  const Budget({
    required this.year,
    required this.month,
    required this.amountMinor,
  });
  factory Budget.fromMap(Map<String, Object?> map) => Budget(
    year: map['year'] as int,
    month: map['month'] as int,
    amountMinor: map['amount_minor'] as int,
  );
  Map<String, Object?> toMap() => {
    'year': year,
    'month': month,
    'amount_minor': amountMinor,
  };
  int remaining(int expenses) => amountMinor - expenses;
  double usage(int expenses) => amountMinor > 0 ? expenses / amountMinor : 0;
}
