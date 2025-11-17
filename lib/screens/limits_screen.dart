import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/limit_model.dart';

class LimitsScreen extends StatefulWidget {
  const LimitsScreen({super.key});

  @override
  State<LimitsScreen> createState() => _LimitsScreenState();
}

class _LimitsScreenState extends State<LimitsScreen> {
  final Map<String, TextEditingController> _controllers = {};
  String _selectedPeriod = 'Mes';
  final List<String> _categories = [
    'Alimentación',
    'Transporte',
    'Salud',
    'Entretenimiento',
    'General',
  ];
  final List<String> _periods = ['Semana', 'Mes', 'Año'];

  @override
  void initState() {
    super.initState();
    for (var cat in _categories) _controllers[cat] = TextEditingController();
    _loadExistingLimits();
  }

  Future<void> _loadExistingLimits() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final fs = FirestoreService();
    final uid = auth.currentUser?.uid;
    if (uid == null) return;

    final limits = await fs.getUserLimits(uid);
    if (limits != null && mounted) {
      setState(() {
        _selectedPeriod = limits.period;
        limits.categoryLimits.forEach((cat, value) {
          if (_controllers.containsKey(cat)) {
            _controllers[cat]!.text = value.toString();
          }
        });
      });
    }
  }

  Future<void> _saveLimits() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final fs = FirestoreService();
    final uid = auth.currentUser?.uid;
    if (uid == null) return;

    final Map<String, double> categoryLimits = {};
    _controllers.forEach((cat, ctrl) {
      categoryLimits[cat] = double.tryParse(ctrl.text) ?? 0.0;
    });

    final limits = LimitModel(
      categoryLimits: categoryLimits,
      period: _selectedPeriod,
    );

    await fs.setUserLimits(uid, limits);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Límites guardados correctamente')),
    );
  }

  @override
  void dispose() {
    for (var ctrl in _controllers.values) ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurar Límites')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ..._categories.map((cat) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: TextField(
                    controller: _controllers[cat],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: '$cat (\$)'),
                  ),
                )),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedPeriod,
              items: _periods
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (v) {
                if (v != null && mounted) setState(() => _selectedPeriod = v);
              },
              decoration: const InputDecoration(labelText: 'Periodo'),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saveLimits,
              child: const Text('Guardar Límites'),
            ),
          ],
        ),
      ),
    );
  }
}
