import 'package:fintrack/screens/login_screen.dart';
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
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Text(
            'No hay usuario autenticado',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 16,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Resumen Financiero',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: PopupMenuButton<String>(
              onSelected: (value) => setState(() => _selectedPeriod = value),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'Semana',
                  child: Row(
                    children: [
                      Icon(Icons.calendar_view_week,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      const Text('Semana'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'Mes',
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      const Text('Mes'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'Año',
                  child: Row(
                    children: [
                      Icon(Icons.calendar_view_month,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      const Text('Año'),
                    ],
                  ),
                ),
              ],
              icon: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Text(
                      _selectedPeriod,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_drop_down,
                        color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<LimitModel?>(
        future: fs.getUserLimits(user.uid),
        builder: (context, limitsSnapshot) {
          if (limitsSnapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingState();
          }

          final limits = limitsSnapshot.data ??
              LimitModel(categoryLimits: {}, period: _selectedPeriod);

          return StreamBuilder<List<TransactionModel>>(
            stream: fs.streamUserTransactions(user.uid),
            builder: (context, txnSnapshot) {
              if (txnSnapshot.connectionState == ConnectionState.waiting) {
                return _buildLoadingState();
              }

              final txns = txnSnapshot.data ?? [];

              // Filtrar segun período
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
                return _buildEmptyState();
              }

              return Padding(
                padding: const EdgeInsets.all(16),
                child: ChartsContent(
                  txns: filteredTxns,
                  limits: limits,
                  period: _selectedPeriod,
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            'Cargando datos...',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.bar_chart_outlined,
            color: AppColors.textSecondary,
            size: 64,
          ),
          const SizedBox(height: 16),
          Text(
            'No hay transacciones',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Agrega transacciones para ver tus gráficos',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class ChartsContent extends StatelessWidget {
  final List<TransactionModel> txns;
  final LimitModel limits;
  final String period;

  const ChartsContent({
    super.key,
    required this.txns,
    required this.limits,
    required this.period,
  });

  final Map<String, Color> categoryColors = const {
    'Alimentación': Color(0xFF6366F1), // Indigo
    'Transporte': Color(0xFF10B981), // Verde esmeralda
    'Salud': Color(0xFFEF4444), // Rojo
    'Entretenimiento': Color(0xFFF59E0B), // Ambar
    'Salario': Color(0xFF8B5CF6), // Violeta
    'General': Color(0xFF6B7280), // Gris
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

    final netBalance = totalIncome - totalExpense;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Resumen financiero
          _buildFinancialSummary(totalIncome, totalExpense, netBalance),
          const SizedBox(height: 24),

          // EL Grafico de pastel
          _buildPieChartSection(categoryExpense, categoryLimits),
          const SizedBox(height: 24),

          // Lista de categorías
          _buildCategoryList(categoryExpense, categoryLimits),
          const SizedBox(
              height: 16), // Espacio extra al final para evitar overflow
        ],
      ),
    );
  }

  Widget _buildFinancialSummary(double income, double expense, double balance) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildSummaryItem(
              'Ingresos', income, AppColors.secondary, Icons.arrow_downward),
          _buildSummaryItem(
              'Gastos', expense, AppColors.error, Icons.arrow_upward),
          _buildSummaryItem(
              'Balance',
              balance,
              balance >= 0 ? AppColors.secondary : AppColors.error,
              balance >= 0 ? Icons.trending_up : Icons.trending_down),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(
      String title, double amount, Color color, IconData icon) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '\$${amount.toStringAsFixed(2)}',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildPieChartSection(
    Map<String, double> categoryExpense,
    Map<String, double> categoryLimits,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Distribución de Gastos',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: PieChart(
                    PieChartData(
                      sections: categoryExpense.entries.map((entry) {
                        final category = entry.key;
                        final value = entry.value;
                        final exceeded = value >
                            (categoryLimits[category] ?? double.infinity);
                        final color = exceeded
                            ? AppColors.error
                            : categoryColors[category] ?? AppColors.primary;

                        return PieChartSectionData(
                          value: value,
                          color: color,
                          title: '',
                          radius: 60,
                          titleStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        );
                      }).toList(),
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 1,
                  child: _buildChartLegend(categoryExpense, categoryLimits),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartLegend(
    Map<String, double> expense,
    Map<String, double> limits,
  ) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: expense.entries.map((entry) {
        final category = entry.key;
        final value = entry.value;
        final exceeded = value > (limits[category] ?? double.infinity);
        final color = exceeded
            ? AppColors.error
            : categoryColors[category] ?? AppColors.primary;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '\$${value.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (exceeded)
                Icon(Icons.warning_amber, color: AppColors.error, size: 16),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCategoryList(
    Map<String, double> expense,
    Map<String, double> limits,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Detalle por Categoría',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          ...expense.entries.map((entry) {
            final category = entry.key;
            final value = entry.value;
            final limit = limits[category] ?? 0;
            final exceeded = limit > 0 && value > limit;
            final percentage = limit > 0 ? (value / limit * 100) : 0;
            final color = categoryColors[category] ?? AppColors.primary;

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          category,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        '\$${value.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: exceeded
                              ? AppColors.error
                              : AppColors.textPrimary,
                        ),
                      ),
                      if (exceeded)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Icon(Icons.warning,
                              color: AppColors.error, size: 16),
                        ),
                    ],
                  ),
                  if (limit > 0) ...[
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: percentage > 1 ? 1 : percentage / 100,
                      backgroundColor: AppColors.background,
                      color: exceeded ? AppColors.error : color,
                      minHeight: 4,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Límite: \$${limit.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          '${percentage.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 12,
                            color: exceeded
                                ? AppColors.error
                                : AppColors.textSecondary,
                            fontWeight:
                                exceeded ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}
