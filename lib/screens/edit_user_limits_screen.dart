import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../models/user_model.dart';
import '../models/limit_model.dart';

class EditUserLimitsScreen extends StatefulWidget {
  final UserModel user;

  const EditUserLimitsScreen({super.key, required this.user});

  @override
  State<EditUserLimitsScreen> createState() => _EditUserLimitsScreenState();
}

class _EditUserLimitsScreenState extends State<EditUserLimitsScreen> {
  final Map<String, TextEditingController> _controllers = {};
  String _period = 'Mes';
  bool _loading = false;

  // Lista de periodos disponibles
  final List<String> _periodOptions = ['Mes', 'Semana'];

  @override
  void initState() {
    super.initState();

    // Inicializamos el periodo seguro
    _period = _periodOptions.contains(widget.user.period)
        ? widget.user.period
        : 'Mes';

    // Creamos controllers para cada categoría
    widget.user.categoryLimits.forEach((key, value) {
      _controllers[key] = TextEditingController(text: value.toString());
    });
  }

  @override
  void dispose() {
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService();

    return Scaffold(
      appBar: AppBar(
        title: Text('Editar límites: ${widget.user.email}'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Dropdown del periodo
              DropdownButtonFormField<String>(
                value: _period,
                decoration: const InputDecoration(
                  labelText: 'Periodo',
                  border: OutlineInputBorder(),
                ),
                items: _periodOptions
                    .map((p) => DropdownMenuItem(
                          value: p,
                          child: Text(p),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val != null && mounted) {
                    setState(() => _period = val);
                  }
                },
              ),
              const SizedBox(height: 16),

              // Campos para cada categoría
              ..._controllers.entries.map((e) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: TextField(
                    controller: e.value,
                    keyboardType:
                        TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: e.key,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                );
              }).toList(),

              const SizedBox(height: 24),

              // Botón de guardar
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else
                ElevatedButton(
                  onPressed: () async {
                    if (!mounted) return;
                    setState(() => _loading = true);

                    try {
                      final newLimits = <String, double>{};
                      _controllers.forEach((key, ctrl) {
                        newLimits[key] = double.tryParse(ctrl.text) ?? 0.0;
                      });

                      final limitModel = LimitModel(
                        categoryLimits: newLimits,
                        period: _period,
                      );

                      await fs.setUserLimits(widget.user.uid, limitModel);

                      if (mounted) {
                        setState(() => _loading = false);
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Límites actualizados')),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        setState(() => _loading = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error: $e')),
                        );
                      }
                    }
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Guardar', style: TextStyle(fontSize: 16)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
