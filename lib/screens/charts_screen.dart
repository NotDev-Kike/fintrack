import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../models/transaction_model.dart';
import '../models/limit_model.dart';

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  String _selectedPeriod = 'Mes';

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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resumen Financiero'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) => setState(() => _selectedPeriod = value),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'Semana', child: Text('Semana')),
              PopupMenuItem(value: 'Mes', child: Text('Mes')),
              PopupMenuItem(value: 'Año', child: Text('Año')),
            ],
            icon: const Icon(Icons.filter_list),
          ),
        ],
      ),
      body: FutureBuilder<LimitModel?>(
        future: fs.getUserLimits(user.uid),
        builder: (context, limitsSnapshot) {
          if (limitsSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final limits = limitsSnapshot.data ??
              LimitModel(categoryLimits: {}, period: _selectedPeriod);

          return StreamBuilder<List<TransactionModel>>(
            stream: fs.streamUserTransactions(user.uid),
            builder: (context, txnSnapshot) {
              if (txnSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final txns = txnSnapshot.data ?? [];

              // Filtrar según período
              final now = DateTime.now();
              final filteredTxns = txns.where((t) {
                switch (_selectedPeriod) {
                  case 'Semana':
                    return t.date
                        .isAfter(now.subtract(const Duration(days: 7)));
                  case 'Mes':
                    return t.date.isAfter(DateTime(now.year, now.month, 1));
                  case 'Año':
                    return t.date.isAfter(DateTime(now.year, 1, 1));
                  default:
                    return true;
                }
              }).toList();

              if (filteredTxns.isEmpty) {
                return const Center(
                    child: Text('No hay transacciones para mostrar.'));
              }

              return Padding(
                padding: const EdgeInsets.all(16),
                child: ChartsContent(
                  txns: filteredTxns,
                  limits: limits,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class ChartsContent extends StatelessWidget {
  final List<TransactionModel> txns;
  final LimitModel limits;

  ChartsContent({super.key, required this.txns, required this.limits});

  final Map<String, Color> categoryColors = const {
    'Alimentación': Color(0xFF4A90E2), // Azul fuerte
    'Transporte': Color(0xFF50E3C2), // Verde agua
    'Salud': Color(0xFFFF4F4F), // Rojo brillante
    'Entretenimiento': Color(0xFFFFA726), // Naranja
    'Salario': Color(0xFF9B59B6), // Morado
    'General': Color(0xFF95A5A6), // Gris
  };

  @override
  Widget build(BuildContext context) {
    double totalIncome = 0;
    double totalExpense = 0;
    final Map<String, double> categoryExpense = {};
    final categoryLimits = limits.categoryLimits;

    for (final t in txns) {
      if (t.type == 'income') {
        totalIncome += t.amount;
      } else {
        totalExpense += t.amount;
        categoryExpense[t.category] =
            (categoryExpense[t.category] ?? 0) + t.amount;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ingresos: \$${totalIncome.toStringAsFixed(2)}  |  Gastos: \$${totalExpense.toStringAsFixed(2)}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        _buildPieChart(categoryExpense, categoryLimits),
        const SizedBox(height: 16),
        const Text(
          'Categorías:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        _buildCategoryIndicators(categoryExpense, categoryLimits),
      ],
    );
  }

  Widget _buildPieChart(
    Map<String, double> categoryExpense,
    Map<String, double> categoryLimits,
  ) {
    return SizedBox(
      height: 260,
      child: PieChart(
        PieChartData(
          sections: categoryExpense.entries.map((entry) {
            final category = entry.key;
            final value = entry.value;

            final exceeded =
                value > (categoryLimits[category] ?? double.infinity);

            final color = exceeded
                ? Colors.red
                : categoryColors[category] ??
                    Colors
                        .primaries[category.hashCode % Colors.primaries.length];

            return PieChartSectionData(
              value: value,
              color: color,
              title: '\$${value.toStringAsFixed(2)}',
              titleStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              radius: 70,
            );
          }).toList(),
          sectionsSpace: 2,
          centerSpaceRadius: 0,
        ),
      ),
    );
  }

  Widget _buildCategoryIndicators(
    Map<String, double> expense,
    Map<String, double> limits,
  ) {
    return Column(
      children: expense.entries.map((entry) {
        final category = entry.key;
        final value = entry.value;
        final exceeded = value > (limits[category] ?? double.infinity);

        final color = exceeded
            ? Colors.red
            : categoryColors[category] ??
                Colors.primaries[category.hashCode % Colors.primaries.length];

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Container(width: 16, height: 16, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$category: \$${value.toStringAsFixed(2)}'
                  '${exceeded ? ' ⚠️ Límite superado!' : ''}',
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
