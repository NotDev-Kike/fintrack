import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction_model.dart';
import '../models/limit_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _userTxnsRef(String uid) =>
      _db.collection('users').doc(uid).collection('transactions');

  DocumentReference<Map<String, dynamic>> _userLimitRef(String uid) =>
      _db.collection('users').doc(uid).collection('settings').doc('limit');

  DocumentReference<Map<String, dynamic>> _userDocRef(String uid) =>
      _db.collection('users').doc(uid);

  Future<void> addTransaction(String uid, TransactionModel txn) async {
    final id = txn.id.isNotEmpty ? txn.id : const Uuid().v4();
    await _userTxnsRef(uid).doc(id).set(txn.toMap());
  }

  Future<void> updateTransaction(String uid, TransactionModel txn) async {
    await _userTxnsRef(uid).doc(txn.id).update(txn.toMap());
  }

  Future<void> deleteTransaction(String uid, String txnId) async {
    await _userTxnsRef(uid).doc(txnId).delete();
  }

  Stream<List<TransactionModel>> streamTransactions(String uid) {
    return _userTxnsRef(uid).orderBy('date', descending: true).snapshots().map(
        (snap) => snap.docs.map((d) => TransactionModel.fromDoc(d)).toList());
  }

  Future<void> setMonthlyLimit(String uid, LimitModel limit) async {
    await _userLimitRef(uid).set(limit.toMap());
  }

  Future<LimitModel?> getMonthlyLimit(String uid) async {
    final doc = await _userLimitRef(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return LimitModel.fromMap(doc.data()!);
  }

  Future<double> getUserMonthlyLimit(String uid) async {
    final lm = await getMonthlyLimit(uid);
    return lm?.amount ?? 0.0;
  }

  Future<double> getMonthlyExpenses(String uid, DateTime date) async {
    final start = Timestamp.fromDate(DateTime(date.year, date.month, 1));
    final end =
        Timestamp.fromDate(DateTime(date.year, date.month + 1, 0, 23, 59, 59));

    final snapshot = await _userTxnsRef(uid)
        .where('type', isEqualTo: 'expense')
        .where('date', isGreaterThanOrEqualTo: start)
        .where('date', isLessThanOrEqualTo: end)
        .get();

    double total = 0;
    for (var doc in snapshot.docs) {
      final val = doc.data()['amount'];
      if (val is num) total += val.toDouble();
    }
    return total;
  }

  Future<double> getTotalExpenses(String uid) async =>
      getMonthlyExpenses(uid, DateTime.now());

  Stream<List<UserModel>> streamUsers() {
    return _db.collection('users').snapshots().asyncMap((snapshot) async {
      List<UserModel> usersList = [];
      for (var doc in snapshot.docs) {
        final uid = doc.id;
        final data = doc.data();
        final email = data['email'] ?? '';

        final limitDoc = await _userLimitRef(uid).get();
        final monthlyLimit = (limitDoc.data()?['amount'] ?? 0).toDouble();

        usersList.add(UserModel(
          uid: uid,
          email: email,
          monthlyLimit: monthlyLimit,
        ));
      }
      return usersList;
    });
  }

  Stream<List<TransactionModel>> streamUserTransactions(String uid) {
    return _userTxnsRef(uid).orderBy('date', descending: true).snapshots().map(
        (snap) => snap.docs.map((d) => TransactionModel.fromDoc(d)).toList());
  }

  Future<void> deleteUser(String uid) async {
    final txns = await _userTxnsRef(uid).get();
    for (var doc in txns.docs) {
      await doc.reference.delete();
    }

    final limitDoc = await _userLimitRef(uid).get();
    if (limitDoc.exists) await limitDoc.reference.delete();

    await _userDocRef(uid).delete();
  }

  Future<void> resetUserLimit(String uid) async {
    await _userLimitRef(uid).set({'amount': 0});
  }

  Future<void> createUserIfNotExists(String uid, String email) async {
    final doc = await _userDocRef(uid).get();
    if (!doc.exists) {
      await _userDocRef(uid).set({
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await setMonthlyLimit(uid, LimitModel(amount: 0));
    }
  }
}
