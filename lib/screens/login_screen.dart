import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/limit_model.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isRegister = false;
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _createUserInFirestore(String uid, String email) async {
    final fs = FirestoreService();
    await fs.createUserIfNotExists(uid, email);

    final limit = await fs.getMonthlyLimit(uid);
    if (limit == null) {
      await fs.setMonthlyLimit(uid, LimitModel(amount: 0));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(title: const Text('FinTrack - Login')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Email
            TextField(
              controller: _emailCtrl,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _passCtrl,
              decoration: const InputDecoration(labelText: 'Contraseña'),
              obscureText: true,
            ),
            const SizedBox(height: 12),

            if (_loading)
              const CircularProgressIndicator()
            else
              ElevatedButton(
                onPressed: () async {
                  setState(() => _loading = true);
                  final email = _emailCtrl.text.trim();
                  final password = _passCtrl.text.trim();

                  try {
                    final userCredential = _isRegister
                        ? await auth.signUpWithEmail(email, password)
                        : await auth.signInWithEmail(email, password);

                    final user = userCredential?.user;
                    if (user != null) {
                      await _createUserInFirestore(user.uid, user.email ?? '');
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  } finally {
                    setState(() => _loading = false);
                  }
                },
                child: Text(_isRegister ? 'Registrar' : 'Iniciar sesión'),
              ),

            TextButton(
              onPressed: () => setState(() => _isRegister = !_isRegister),
              child: Text(_isRegister
                  ? '¿Ya tienes cuenta? Inicia sesión'
                  : '¿No tienes cuenta? Regístrate'),
            ),
            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: () async {
                setState(() => _loading = true);
                try {
                  final userCredential = await auth.signInWithGoogle();
                  final user = userCredential?.user;
                  if (user != null) {
                    await _createUserInFirestore(user.uid, user.email ?? '');
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error Google Sign-In: $e')),
                  );
                } finally {
                  setState(() => _loading = false);
                }
              },
              icon: const Icon(Icons.login),
              label: const Text('Entrar con Google'),
            ),
          ],
        ),
      ),
    );
  }
}
