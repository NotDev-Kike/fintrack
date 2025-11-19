class LimitModel {
  final Map<String, double> categoryLimits; // Límites por categoría
  final String period; // Semana, Mes, Año

  LimitModel({
    required this.categoryLimits,
    required this.period,
  });

  // Convertir a Map para Firestore
  Map<String, dynamic> toMap() {
    return {
      'categoryLimits': categoryLimits,
      'period': period,
      'monthlyLimit': categoryLimits.values.fold(0.0, (a, b) => a + b),
    };
  }

  // Crear desde Map de Firestore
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
