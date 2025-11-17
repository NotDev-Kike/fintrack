import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/limit_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(title: const Text('FinTrack - Login')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildEmailField(),
            const SizedBox(height: 12),
            _buildPasswordField(),
            const SizedBox(height: 12),
            _loading
                ? const CircularProgressIndicator()
                : _buildPrimaryButton(auth),
            const SizedBox(height: 8),
            _buildToggleButton(),
            const SizedBox(height: 12),
            _buildGoogleSignInButton(auth),
          ],
        ),
      ),
    );
  }

  Widget _buildEmailField() {
    return TextField(
      controller: _emailCtrl,
      decoration: const InputDecoration(labelText: 'Email'),
      keyboardType: TextInputType.emailAddress,
    );
  }

  Widget _buildPasswordField() {
    return TextField(
      controller: _passCtrl,
      decoration: const InputDecoration(labelText: 'Contraseña'),
      obscureText: true,
    );
  }

  Widget _buildPrimaryButton(AuthService auth) {
    return ElevatedButton(
      onPressed: () => _handleEmailAuth(auth),
      child: Text(_isRegister ? 'Registrar' : 'Iniciar sesión'),
    );
  }

  Widget _buildToggleButton() {
    return TextButton(
      onPressed: () => setState(() => _isRegister = !_isRegister),
      child: Text(
        _isRegister
            ? '¿Ya tienes cuenta? Inicia sesión'
            : '¿No tienes cuenta? Regístrate',
      ),
    );
  }

  Widget _buildGoogleSignInButton(AuthService auth) {
    return ElevatedButton.icon(
      onPressed: () => _handleGoogleSignIn(auth),
      icon: const Icon(Icons.login),
      label: const Text('Entrar con Google'),
    );
  }

  // ---------------- EMAIL AUTH ----------------
  Future<void> _handleEmailAuth(AuthService auth) async {
    final email = _emailCtrl.text.trim();
    final password = _passCtrl.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showError('Email y contraseña son obligatorios.');
      return;
    }

    setState(() => _loading = true);

    try {
      final userCredential = _isRegister
          ? await auth.signUpWithEmail(email, password)
          : await auth.signInWithEmail(email, password);

      final user = userCredential?.user;
      if (user != null) {
        await _createUserInFirestore(user.uid, user.email ?? '');
        // Redirección la maneja tu Root
      }
    } catch (e) {
      _showError('Error: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ---------------- GOOGLE AUTH ----------------
  Future<void> _handleGoogleSignIn(AuthService auth) async {
    setState(() => _loading = true);

    try {
      final userCredential = await auth.signInWithGoogle();
      final user = userCredential?.user;
      if (user != null) {
        await _createUserInFirestore(user.uid, user.email ?? '');
        // Redirección la maneja tu Root
      }
    } catch (e) {
      _showError('Error Google Sign-In: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ---------------- CREATE FIRESTORE USER ----------------
  Future<void> _createUserInFirestore(String uid, String email) async {
    final fs = FirestoreService();

    final docRef = fs.getUserDocRef(uid);
    final doc = await docRef.get();
    if (!doc.exists) {
      await docRef.set({
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Inicializamos límites vacíos
      final emptyLimits = LimitModel(
        categoryLimits: {
          'Alimentación': 0,
          'Transporte': 0,
          'Salud': 0,
          'Entretenimiento': 0,
          'General': 0,
        },
        period: 'Mes',
      );
      await fs.setUserLimits(uid, emptyLimits);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
