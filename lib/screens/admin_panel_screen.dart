import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../models/user_model.dart';

class AdminPanelScreen extends StatelessWidget {
  const AdminPanelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: const Text('Panel de Administración')),
      body: StreamBuilder<List<UserModel>>(
        stream: firestoreService.streamUsers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final users = snapshot.data ?? [];
          if (users.isEmpty) {
            return const Center(child: Text('No hay usuarios registrados'));
          }

          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                child: ListTile(
                  title: Text(user.email),
                  subtitle: Text(
                      'Límite mensual: \$${user.monthlyLimit?.toStringAsFixed(2) ?? '0.00'}'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'reset') {
                        await firestoreService.resetUserLimit(user.uid);
                      } else if (value == 'delete') {
                        await firestoreService.deleteUser(user.uid);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'reset',
                        child: Text('Resetear límite'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Eliminar usuario'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
