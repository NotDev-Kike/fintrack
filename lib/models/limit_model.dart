class LimitModel {
  final double amount;
  LimitModel({required this.amount});

  Map<String, dynamic> toMap() {
    return {'amount': amount};
  }

  factory LimitModel.fromMap(Map<String, dynamic> map) {
    return LimitModel(
      amount: (map['amount'] ?? 0).toDouble(),
    );
  }
}
