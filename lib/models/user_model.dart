class UserModel {
  final String uid;
  final String email;
  final Map<String, double> categoryLimits;
  final String period;
  final double monthlyLimit;
  final String role; // 'admin' o 'user'

  UserModel({
    required this.uid,
    required this.email,
    required this.categoryLimits,
    required this.period,
    required this.monthlyLimit,
    this.role = 'user', // por defecto user
  });

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    final Map<String, double> catLimits = {};

    final rawLimits = map['categoryLimits'];

    if (rawLimits is Map) {
      // Convertimos claves a string y valores a double
      rawLimits.forEach((k, v) {
        catLimits[k.toString()] = (v ?? 0).toDouble();
      });
    } else {
      // Si viene null, lista u otro tipo, lo normalizamos vacío
      catLimits.clear();
    }

    final period = map['period']?.toString() ?? 'Mes';
    final monthlyLimit = catLimits.values.fold(0.0, (a, b) => a + b);
    final role = map['role']?.toString() ?? 'user';

    return UserModel(
      uid: uid,
      email: map['email']?.toString() ?? '',
      categoryLimits: catLimits,
      period: period,
      monthlyLimit: monthlyLimit,
      role: role,
    );
  }

  Map<String, dynamic> toPigeonMap() {
    return {
      'uid': uid,
      'email': email,
      'categoryLimits': categoryLimits,
      'period': period,
      'monthlyLimit': monthlyLimit,
      'role': role,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'categoryLimits': categoryLimits,
      'period': period,
      'monthlyLimit': monthlyLimit,
      'role': role,
    };
  }
}
