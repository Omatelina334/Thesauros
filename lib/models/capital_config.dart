class CapitalConfig {
  final String monthKey; // Format: YYYY-MM
  final double manualCapital;
  final bool useActualIncome;

  const CapitalConfig({
    required this.monthKey,
    required this.manualCapital,
    required this.useActualIncome,
  });

  CapitalConfig copyWith({
    String? monthKey,
    double? manualCapital,
    bool? useActualIncome,
  }) {
    return CapitalConfig(
      monthKey: monthKey ?? this.monthKey,
      manualCapital: manualCapital ?? this.manualCapital,
      useActualIncome: useActualIncome ?? this.useActualIncome,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'month_key': monthKey,
      'manual_capital': manualCapital,
      'use_actual_income': useActualIncome ? 1 : 0,
    };
  }

  factory CapitalConfig.fromMap(Map<String, dynamic> map) {
    return CapitalConfig(
      monthKey: map['month_key'] as String,
      manualCapital: (map['manual_capital'] as num).toDouble(),
      useActualIncome: (map['use_actual_income'] as int) == 1,
    );
  }
}
