import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/transaction_model.dart';
import '../models/limit_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ---------------- USER DOCUMENT REFERENCE ----------------
  DocumentReference<Map<String, dynamic>> getUserDocRef(String uid) =>
      _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _userTxnsRef(String uid) =>
      getUserDocRef(uid).collection('transactions');

  DocumentReference<Map<String, dynamic>> _userLimitRef(String uid) =>
      getUserDocRef(uid).collection('settings').doc('limit');

  // ============================================================
  // ---------------------- TRANSACTIONS -------------------------
  // ============================================================

  /// Agregar transacción
  Future<void> addTransaction(String uid, TransactionModel txn) async {
    final docRef = txn.id.isNotEmpty
        ? _userTxnsRef(uid).doc(txn.id)
        : _userTxnsRef(uid).doc();

    txn.id = docRef.id;
    await docRef.set(txn.toMap());
  }

  /// Actualizar transacción
  Future<void> updateTransaction(String uid, TransactionModel txn) async {
    await _userTxnsRef(uid).doc(txn.id).update(txn.toMap());
  }

  /// Eliminar transacción
  Future<void> deleteTransaction(String uid, String txnId) async {
    await _userTxnsRef(uid).doc(txnId).delete();
  }

  /// Stream de transacciones del usuario
  Stream<List<TransactionModel>> streamUserTransactions(String uid,
      {String? type}) {
    Query<Map<String, dynamic>> query =
        _userTxnsRef(uid).orderBy('date', descending: true);

    if (type != null) {
      query = query.where('type', isEqualTo: type);
    }

    return query.snapshots().map(
          (snap) =>
              snap.docs.map((doc) => TransactionModel.fromDoc(doc)).toList(),
        );
  }

  /// Total de gastos del mes
  Future<double> getMonthlyExpenses(String uid, DateTime date) async {
    final start = Timestamp.fromDate(DateTime(date.year, date.month, 1));
    final end = Timestamp.fromDate(
      DateTime(date.year, date.month + 1, 0, 23, 59, 59),
    );

    final snapshot = await _userTxnsRef(uid)
        .where('type', isEqualTo: 'expense')
        .where('date', isGreaterThanOrEqualTo: start)
        .where('date', isLessThanOrEqualTo: end)
        .orderBy('date', descending: true)
        .get();

    double total = 0.0;
    for (var doc in snapshot.docs) {
      final val = doc.data()['amount'];
      if (val is num) total += val.toDouble();
    }
    return total;
  }

  // ============================================================
  // ------------------------- LIMITS ----------------------------
  // ============================================================

  Future<void> setUserLimits(String uid, LimitModel limits) async {
    await _userLimitRef(uid).set(limits.toMap());
  }

  Future<LimitModel?> getUserLimits(String uid) async {
    final doc = await _userLimitRef(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return LimitModel.fromMap(doc.data()!);
  }

  /// Devuelve el límite mensual total del usuario
  Future<double> getUserMonthlyLimit(String uid) async {
    final limits = await getUserLimits(uid);
    if (limits == null) return 0.0;
    // Asegurarse que el fold solo suma doubles
    return limits.categoryLimits.values.fold<double>(0.0, (a, b) => a + b);
  }

  // ============================================================
  // ---------------------- USERS (ADMIN) ------------------------
  // ============================================================

  Stream<List<UserModel>> streamUsers() {
    return _db.collection('users').snapshots().asyncMap((snapshot) async {
      final List<UserModel> usersList = [];

      for (var doc in snapshot.docs) {
        final uid = doc.id;
        final data = doc.data();

        final limitDoc = await _userLimitRef(uid).get();
        Map<String, double> catLimits = {};
        String period = 'Mes';
        String role = data['role'] ?? 'user';

        if (limitDoc.exists && limitDoc.data() != null) {
          final raw = limitDoc.data()!['categoryLimits'];
          if (raw is Map) {
            raw.forEach((k, v) {
              catLimits[k] = (v ?? 0).toDouble();
            });
          }
          period = limitDoc.data()!['period'] ?? 'Mes';
        }

        usersList.add(
          UserModel(
            uid: uid,
            email: data['email'] ?? '',
            categoryLimits: catLimits,
            period: period,
            monthlyLimit: catLimits.values.fold<double>(0.0, (a, b) => a + b),
            role: role,
          ),
        );
      }

      return usersList;
    });
  }

  Future<void> deleteUser(String uid) async {
    final txns = await _userTxnsRef(uid).get();
    for (var doc in txns.docs) {
      await doc.reference.delete();
    }

    final limitDoc = await _userLimitRef(uid).get();
    if (limitDoc.exists) await limitDoc.reference.delete();

    await getUserDocRef(uid).delete();
  }

  Future<void> resetUserLimits(String uid) async {
    await _userLimitRef(uid).set({
      'categoryLimits': {},
      'period': 'Mes',
    });
  }

  Future<void> createUserIfNotExists(String uid, String email) async {
    final doc = await getUserDocRef(uid).get();

    if (!doc.exists) {
      await getUserDocRef(uid).set({
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
        'role': 'user',
      });

      await setUserLimits(uid, LimitModel(categoryLimits: {}, period: 'Mes'));
    }
  }
}
