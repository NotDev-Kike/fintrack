class UserModel {
  final String uid;
  final String email;
  final double? monthlyLimit;

  UserModel({
    required this.uid,
    required this.email,
    this.monthlyLimit,
  });

  factory UserModel.fromMap(String uid, Map<String, dynamic> data) {
    return UserModel(
      uid: uid,
      email: data['email'] ?? 'Sin email',
      monthlyLimit:
          data['settings'] != null && data['settings']['limit'] != null
              ? (data['settings']['limit'] as num).toDouble()
              : null,
    );
  }
}
