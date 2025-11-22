class LimitModel {
  final Map<String, double> categoryLimits;
  final String period;

  LimitModel({
    required this.categoryLimits,
    required this.period,
  });

  Map<String, dynamic> toMap() {
    return {
      'categoryLimits': categoryLimits,
      'period': period,
      'monthlyLimit': categoryLimits.values.fold(0.0, (a, b) => a + b),
    };
  }

  factory LimitModel.fromMap(Map<String, dynamic> map) {
    final Map<String, double> catLimits = {};
    if (map['categoryLimits'] != null) {
      map['categoryLimits'].forEach((k, v) {
        catLimits[k] = (v ?? 0).toDouble();
      });
    }

    return LimitModel(
      categoryLimits: catLimits,
      period: map['period'] ?? 'Mes',
    );
  }
}
