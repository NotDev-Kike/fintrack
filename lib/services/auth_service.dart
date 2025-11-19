import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  AuthService() {
    _auth.setLanguageCode('es');
  }

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  final CollectionReference _users =
      FirebaseFirestore.instance.collection('users');

  /// Crear usuario en Firestore si no existe
  Future<void> createUserIfNotExists(User user) async {
    final doc = await _users.doc(user.uid).get();
    if (!doc.exists) {
      await _users.doc(user.uid).set({
        'email': user.email,
        'role': 'user',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  /// Registro con email
  Future<UserCredential?> signUpWithEmail(String email, String password) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      await createUserIfNotExists(userCredential.user!);
      await userCredential.user?.getIdToken(true);
      notifyListeners();
      return userCredential;
    } on FirebaseAuthException catch (e) {
      throw _handleFirebaseAuthError(e);
    }
  }

  /// Login con email
  Future<UserCredential?> signInWithEmail(String email, String password) async {
    try {
      await _googleSignIn.signOut();

      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      await createUserIfNotExists(userCredential.user!);
      await userCredential.user?.getIdToken(true);
      notifyListeners();
      return userCredential;
    } on FirebaseAuthException catch (e) {
      throw _handleFirebaseAuthError(e);
    }
  }

  /// Login con Google
  Future<UserCredential?> signInWithGoogle() async {
    try {
      await _googleSignIn.signOut();

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final googleAuth = await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);

      await createUserIfNotExists(userCredential.user!);
      await userCredential.user?.getIdToken(true);
      notifyListeners();
      return userCredential;
    } on FirebaseAuthException catch (e) {
      throw _handleFirebaseAuthError(e);
    }
  }

  /// Cerrar sesión
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      await _googleSignIn.signOut();
      notifyListeners();
    } catch (e) {
      debugPrint('Error al cerrar sesión: $e');
      rethrow;
    }
  }

  /// Refrescar token
  Future<void> refreshIdToken() async {
    if (_auth.currentUser != null) {
      await _auth.currentUser!.getIdToken(true);
      notifyListeners();
    }
  }

  /// Manejo de errores
  Exception _handleFirebaseAuthError(FirebaseAuthException e) {
    String message;
    switch (e.code) {
      case 'invalid-email':
        message = 'Correo electrónico inválido.';
        break;
      case 'user-disabled':
        message = 'Usuario deshabilitado.';
        break;
      case 'user-not-found':
        message = 'Usuario no encontrado.';
        break;
      case 'wrong-password':
        message = 'Contraseña incorrecta.';
        break;
      case 'email-already-in-use':
        message = 'El correo ya está registrado.';
        break;
      case 'operation-not-allowed':
        message = 'Operación no permitida.';
        break;
      case 'weak-password':
        message = 'La contraseña es demasiado débil.';
        break;
      default:
        message = e.message ?? 'Error de autenticación.';
    }
    return Exception(message);
  }
}
