import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../models/transaction_model.dart';
import '../widgets/category_dropdown.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String _category = 'General';
  String _type = 'expense';
  DateTime _date = DateTime.now();
  bool _loading = false;

  final _categories = [
    'General',
    'Alimentación',
    'Transporte',
    'Salud',
    'Entretenimiento',
    'Salario'
  ];

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context, listen: false);
    final fs = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: const Text('Añadir Transacción')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Monto'),
            ),
            const SizedBox(height: 8),
            CategoryDropdown(
              value: _category,
              categories: _categories,
              onChanged: (val) {
                if (val != null && mounted) {
                  setState(() => _category = val);
                }
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('Tipo:'),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Gasto'),
                  selected: _type == 'expense',
                  onSelected: (_) {
                    if (mounted) {
                      setState(() => _type = 'expense');
                    }
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Ingreso'),
                  selected: _type == 'income',
                  onSelected: (_) {
                    if (mounted) {
                      setState(() => _type = 'income');
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(labelText: 'Nota (opcional)'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text('Fecha: ${_date.toLocal().toString().split(' ')[0]}'),
                TextButton(
                  onPressed: () async {
                    final navigator = Navigator.of(context);

                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );

                    if (picked != null && mounted) {
                      setState(() => _date = picked);
                    }
                  },
                  child: const Text('Cambiar'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_loading)
              const CircularProgressIndicator()
            else
              ElevatedButton(
                onPressed: () async {
                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);

                  final text = _amountCtrl.text.trim();
                  if (text.isEmpty || double.tryParse(text) == null) {
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Monto inválido')),
                    );
                    return;
                  }

                  setState(() => _loading = true);

                  try {
                    final uid = auth.currentUser!.uid;
                    final amount = double.parse(text);

                    final txn = TransactionModel(
                      id: '',
                      amount: amount,
                      category: _category,
                      type: _type,
                      note: _noteCtrl.text,
                      date: _date,
                    );

                    await fs.addTransaction(uid, txn);

                    if (_type == 'expense') {
                      final monthlyLimit = await fs.getUserMonthlyLimit(uid);
                      final totalExpenses =
                          await fs.getMonthlyExpenses(uid, DateTime.now());

                      if (monthlyLimit > 0 && totalExpenses > monthlyLimit) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              '¡Atención! Superaste tu límite mensual de \$${monthlyLimit.toStringAsFixed(2)}',
                            ),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }

                    navigator.pop();
                  } catch (e) {
                    messenger.showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  } finally {
                    if (mounted) {
                      setState(() => _loading = false);
                    }
                  }
                },
                child: const Text('Guardar'),
              ),
          ],
        ),
      ),
    );
  }
}
