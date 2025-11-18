import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/transaction_model.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class EditTransactionScreen extends StatefulWidget {
  final TransactionModel transaction;

  const EditTransactionScreen({super.key, required this.transaction});

  @override
  State<EditTransactionScreen> createState() => _EditTransactionScreenState();
}

class _EditTransactionScreenState extends State<EditTransactionScreen> {
  late TextEditingController amountController;
  late TextEditingController noteController;
  late String category;
  late String type;
  late DateTime date;

  final List<String> categories = [
    'Alimentación',
    'Transporte',
    'Salud',
    'Entretenimiento',
    'Otros'
  ];

  final List<String> types = ['expense', 'income'];

  @override
  void initState() {
    super.initState();
    amountController =
        TextEditingController(text: widget.transaction.amount.toString());
    noteController = TextEditingController(text: widget.transaction.note);
    category = widget.transaction.category;
    type = widget.transaction.type;
    date = widget.transaction.date;

    // Añadir categoría actual si no está en la lista
    if (!categories.contains(category)) {
      categories.add(category);
    }
  }

  @override
  void dispose() {
    amountController.dispose();
    noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService();
    final auth = Provider.of<AuthService>(context, listen: false);
    final user = auth.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text("Editar Transacción")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Monto
            TextField(
              controller: amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: "Monto"),
            ),
            const SizedBox(height: 12),

            // Nota
            TextField(
              controller: noteController,
              decoration: const InputDecoration(labelText: "Nota"),
            ),
            const SizedBox(height: 12),

            // Categoría
            DropdownButtonFormField<String>(
              value: category,
              items: categories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => category = val);
              },
              decoration: const InputDecoration(labelText: "Categoría"),
            ),
            const SizedBox(height: 12),

            // Tipo
            DropdownButtonFormField<String>(
              value: type,
              items: types
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => type = val);
              },
              decoration: const InputDecoration(labelText: "Tipo"),
            ),
            const SizedBox(height: 12),

            // Fecha
            Row(
              children: [
                const Text("Fecha: "),
                TextButton(
                  child: Text(DateFormat('dd/MM/yyyy').format(date)),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => date = picked);
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Botón Guardar
            ElevatedButton(
              onPressed: () async {
                if (user == null) return;

                widget.transaction.amount =
                    double.tryParse(amountController.text) ??
                        widget.transaction.amount;
                widget.transaction.note = noteController.text;
                widget.transaction.category = category;
                widget.transaction.type = type;
                widget.transaction.date = date;

                await fs.updateTransaction(user.uid, widget.transaction);

                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text("Transacción actualizada exitosamente")),
                  );
                }
              },
              child: const Text("Guardar cambios"),
            ),
          ],
        ),
      ),
    );
  }
}
