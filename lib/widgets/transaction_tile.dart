import 'package:flutter/material.dart';
import '../models/transaction_model.dart';
import 'package:intl/intl.dart';

class TransactionTile extends StatelessWidget {
  final TransactionModel txn;

  const TransactionTile({super.key, required this.txn});

  @override
  Widget build(BuildContext context) {
    final formattedDate = DateFormat('dd/MM/yyyy').format(txn.date);
    return ListTile(
      title: Text('${txn.category} - ${txn.type}'),
      subtitle: Text('${txn.note}\n$formattedDate'),
      trailing: Text(
        '\$${txn.amount.toStringAsFixed(2)}',
        style: TextStyle(
          color: txn.type == 'expense' ? Colors.red : Colors.green,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
