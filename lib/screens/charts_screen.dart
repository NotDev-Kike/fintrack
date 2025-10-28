import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../models/transaction_model.dart';

class ChartsScreen extends StatelessWidget {
  const ChartsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context, listen: false);
    final fs = FirestoreService();
    final user = auth.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('No hay usuario autenticado')),
      );
    }

    final Map<String, double> categoryLimits = {
      'Alimentación': 500,
      'Transporte': 300,
      'Salud': 200,
      'Entretenimiento': 150,
      'Salario': double.infinity,
      'General': double.infinity,
    };

    final List<Color> colors = [
      Colors.indigo,
      Colors.green,
      Colors.red,
      Colors.orange,
      Colors.purple,
      Colors.blue,
      Colors.brown,
      Colors.cyan,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Resumen Financiero')),
      body: StreamBuilder<List<TransactionModel>>(
        stream: fs.streamTransactions(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final txns = snapshot.data ?? [];
          if (txns.isEmpty) {
            return const Center(
                child: Text('No hay transacciones para mostrar.'));
          }

          double totalIncome = 0;
          double totalExpense = 0;
          final Map<String, double> categoryExpense = {};

          for (var t in txns) {
            if (t.type == 'income') {
              totalIncome += t.amount;
            } else {
              totalExpense += t.amount;
              categoryExpense[t.category] =
                  (categoryExpense[t.category] ?? 0) + t.amount;
            }
          }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ingresos: \$${totalIncome.toStringAsFixed(2)}  |  Gastos: \$${totalExpense.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 250,
                  child: PieChart(
                    PieChartData(
                      sections: categoryExpense.entries.map((e) {
                        final idx =
                            categoryExpense.keys.toList().indexOf(e.key);
                        final exceeded = e.value >
                            (categoryLimits[e.key] ?? double.infinity);
                        final color =
                            exceeded ? Colors.red : colors[idx % colors.length];
                        return PieChartSectionData(
                          value: e.value,
                          color: color,
                          title: '\$${e.value.toStringAsFixed(2)}',
                          radius: 70,
                          titleStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white),
                        );
                      }).toList(),
                      sectionsSpace: 2,
                      centerSpaceRadius: 0,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Categorías:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: categoryExpense.entries.map((e) {
                    final idx = categoryExpense.keys.toList().indexOf(e.key);
                    final exceeded =
                        e.value > (categoryLimits[e.key] ?? double.infinity);
                    final color =
                        exceeded ? Colors.red : colors[idx % colors.length];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Container(
                            width: 16,
                            height: 16,
                            color: color,
                          ),
                          const SizedBox(width: 8),
                          Text(
                              '${e.key}: \$${e.value.toStringAsFixed(2)}${exceeded ? ' ⚠️ Límite superado!' : ''}'),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
