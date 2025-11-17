import 'package:flutter/material.dart';

class DatePickerField extends StatelessWidget {
  final DateTime date;
  final ValueChanged<DateTime> onDateChanged;

  const DatePickerField({
    super.key,
    required this.date,
    required this.onDateChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('Fecha: ${date.toLocal().toString().split(' ')[0]}'),
        TextButton(
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: date,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (picked != null) onDateChanged(picked);
          },
          child: const Text('Cambiar'),
        ),
      ],
    );
  }
}
