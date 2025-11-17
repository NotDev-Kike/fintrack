import 'package:cloud_firestore/cloud_firestore.dart';

class TransactionModel {
  String id; // mutable para poder asignarlo desde FirestoreService
  final double amount;
  final String category;
  final String type; // 'expense' o 'income'
  final DateTime date;
  final String note;

  TransactionModel({
    this.id = '',
    required this.amount,
    required this.category,
    required this.type,
    required this.date,
    required this.note,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'amount': amount,
        'category': category,
        'type': type,
        'note': note,
        'date': Timestamp.fromDate(date),
      };

  factory TransactionModel.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    DateTime parsedDate;
    final rawDate = data['date'];

    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    return TransactionModel(
      id: data['id'] ?? doc.id, // usa el doc id si no hay 'id' en el map
      amount: (data['amount'] ?? 0).toDouble(),
      category: data['category'] ?? '',
      type: data['type'] ?? 'expense',
      note: data['note'] ?? '',
      date: parsedDate,
    );
  }
}
