import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/limit_model.dart';

class UserLimitsScreen extends StatefulWidget {
  const UserLimitsScreen({super.key});

  @override
  State<UserLimitsScreen> createState() => _UserLimitsScreenState();
}

class _UserLimitsScreenState extends State<UserLimitsScreen> {
  final Map<String, TextEditingController> _controllers = {};
  String _period = 'Mes';
  bool _loading = false;

  final List<String> _categories = [
    'Alimentos',
    'Transporte',
    'Entretenimiento',
    'Salud',
    'Otros'
  ];

  @override
  void initState() {
    super.initState();
    _loadLimits();
  }

  Future<void> _loadLimits() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final fs = FirestoreService();
    final user = auth.currentUser;
    if (user == null) return;

    final LimitModel? limitModel = await fs.getUserLimits(user.uid);

    setState(() {
      _period = limitModel?.period ?? 'Mes';
      for (var cat in _categories) {
        _controllers[cat] = TextEditingController(
            text: limitModel?.categoryLimits[cat]?.toString() ?? '0');
      }
    });
  }

  @override
  void dispose() {
    for (var c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context, listen: false);
    final fs = FirestoreService();
    final user = auth.currentUser;
    if (user == null)
      return const Scaffold(body: Center(child: Text('No hay usuario')));

    return Scaffold(
      appBar: AppBar(title: const Text('Establecer Límites')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    DropdownButton<String>(
                      value: _period,
                      items: const [
                        DropdownMenuItem(value: 'Mes', child: Text('Mes')),
                        DropdownMenuItem(
                            value: 'Semana', child: Text('Semana')),
                      ],
                      onChanged: (val) {
                        if (val != null && mounted)
                          setState(() => _period = val);
                      },
                    ),
                    const SizedBox(height: 16),
                    ..._categories.map((cat) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: TextField(
                          controller: _controllers[cat],
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: cat,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      );
                    }).toList(),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () async {
                        setState(() => _loading = true);

                        final newLimits = <String, double>{};
                        for (var entry in _controllers.entries) {
                          newLimits[entry.key] =
                              double.tryParse(entry.value.text) ?? 0.0;
                        }

                        final limitModel = LimitModel(
                            categoryLimits: newLimits, period: _period);

                        await fs.setUserLimits(user.uid, limitModel);

                        if (mounted) {
                          setState(() => _loading = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content:
                                    Text('Límites guardados correctamente')),
                          );
                        }
                      },
                      child: const Text('Guardar Límites'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
