import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../models/user_model.dart';
import '../models/transaction_model.dart';
import 'package:intl/intl.dart';

class UserDetailsScreen extends StatelessWidget {
  final UserModel user;

  const UserDetailsScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: Text('Detalles: ${user.email}')),
      body: StreamBuilder<List<TransactionModel>>(
        stream: fs.streamUserTransactions(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final txns = snapshot.data ?? [];
          if (txns.isEmpty) {
            return const Center(child: Text('No hay transacciones'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Límites del usuario (${user.period}):',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              ...user.categoryLimits.entries.map(
                  (e) => Text('${e.key}: \$${e.value.toStringAsFixed(2)}')),
              const SizedBox(height: 16),
              const Text('Transacciones:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              ...txns.map((txn) {
                final date = DateFormat('dd/MM/yyyy').format(txn.date);
                return ListTile(
                  title: Text('${txn.category} - ${txn.type}'),
                  subtitle: Text('${txn.note}\n$date'),
                  trailing: Text('\$${txn.amount.toStringAsFixed(2)}',
                      style: TextStyle(
                          color:
                              txn.type == 'expense' ? Colors.red : Colors.green,
                          fontWeight: FontWeight.bold)),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
