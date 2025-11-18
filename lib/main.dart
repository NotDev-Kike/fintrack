import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'services/auth_service.dart';
import 'services/firestore_service.dart';

import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/admin_panel_screen.dart';
import 'screens/add_transaction_screen.dart';
import 'screens/user_limits_screen.dart';

import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const FinTrackApp());
}

class FinTrackApp extends StatelessWidget {
  const FinTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
      ],
      child: MaterialApp(
        title: 'FinTrack',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(primarySwatch: Colors.indigo),
        home: const Root(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/home': (context) => const HomeScreen(),
          '/admin': (context) => const AdminPanelScreen(),
          '/add-transaction': (context) => const AddTransactionScreen(),
          '/user-limits': (context) => const UserLimitsScreen(),
        },
      ),
    );
  }
}

class Root extends StatelessWidget {
  const Root({super.key});

  /// 🚀 Ahora usamos FirestoreService para asegurar que el usuario exista
  Future<String> _loadUserRole(User user) async {
    final fs = FirestoreService();

    // Si no existe, lo crea con email, role, limits, settings, etc.
    await fs.createUserIfNotExists(user.uid, user.email ?? '');

    // Ahora obtenemos su rol desde Firestore
    final doc = await fs
        .getUserDocRef(user.uid)
        .get(); // más limpio que usar FirebaseFirestore directo

    if (!doc.exists) return 'user';

    final data = doc.data();
    return data?['role'] ?? 'user';
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);

    return StreamBuilder<User?>(
      stream: auth.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        if (snapshot.hasError) {
          return const Scaffold(
              body: Center(child: Text('Error de autenticación')));
        }

        final user = snapshot.data;
        if (user == null) {
          return const LoginScreen();
        }

        return FutureBuilder<String>(
          future: _loadUserRole(user),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Scaffold(
                  body: Center(child: CircularProgressIndicator()));
            }

            final role = snapshot.data ?? 'user';

            return role == 'admin'
                ? const AdminPanelScreen()
                : const HomeScreen();
          },
        );
      },
    );
  }
}
