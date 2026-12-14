import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _emailField = TextEditingController();
  final _passwordField = TextEditingController();

  void _showSnack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _doRegister() async {
    try {
      final auth = FirebaseAuth.instance;
      await auth.createUserWithEmailAndPassword(
        email: _emailField.text.trim(),
        password: _passwordField.text,
      );
      // Firebase langsung login setelah daftar, jadi di-logout lagi
      await auth.signOut();

      if (!mounted) return;
      _showSnack('Register berhasil! Silakan login.');
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      const messages = {
        'email-already-in-use': 'email sudah di gunakan',
        'weak-password': 'password lemah',
      };
      _showSnack(messages[e.code] ?? e.message ?? 'register Gagal Euy');
    }
  }

  @override
  void dispose() {
    _emailField.dispose();
    _passwordField.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Halaman Register')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.person_add, size: 85),
              const SizedBox(height: 10),
              TextField(
                controller: _emailField,
                decoration: const InputDecoration(
                  labelText: 'email baru',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _passwordField,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'password baru',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 15),
              ElevatedButton(
                onPressed: _doRegister,
                child: const Text('Register Sekarang'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}