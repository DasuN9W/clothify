import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import '../services/firebase_service.dart';
import 'register_screen.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _service = FirebaseService();
  final _secureStorage = const FlutterSecureStorage();
  final _auth = LocalAuthentication();

  bool _loading = false;
  bool _fingerprintAvailable = false;

  @override
  void initState() {
    super.initState();
    _checkFingerprintStatus();
  }

  Future<void> _checkFingerprintStatus() async {
    final isEnabled = await _secureStorage.read(key: 'fingerprintEnabled');
    final canCheck = await _auth.canCheckBiometrics;
    if (isEnabled == 'true' && canCheck) {
      setState(() => _fingerprintAvailable = true);
    }
  }

  Future<void> _login() async {
    setState(() => _loading = true);
    try {
      await _service.login(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );

      // Save credentials if fingerprint login is enabled
      final isEnabled = await _secureStorage.read(key: 'fingerprintEnabled');
      if (isEnabled == 'true') {
        await _secureStorage.write(
          key: 'email',
          value: _emailController.text.trim(),
        );
        await _secureStorage.write(
          key: 'password',
          value: _passwordController.text.trim(),
        );
      }

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _loginWithFingerprint() async {
    bool authenticated = await _auth.authenticate(
      localizedReason: 'Scan your fingerprint to login',
      options: const AuthenticationOptions(biometricOnly: true),
    );

    if (authenticated) {
      final email = await _secureStorage.read(key: 'email');
      final password = await _secureStorage.read(key: 'password');

      if (email != null && password != null) {
        setState(() => _loading = true);
        try {
          await _service.login(email, password);
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const HomeScreen()),
            );
          }
        } catch (e) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Login failed: $e')));
        } finally {
          setState(() => _loading = false);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No saved credentials found')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "Clothify",
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            const SizedBox(height: 20),
            _loading
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                    ),
                    child: const Text("Login"),
                  ),
            if (_fingerprintAvailable) ...[
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _loginWithFingerprint,
                icon: const Icon(Icons.fingerprint),
                label: const Text("Login with Fingerprint"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              ),
            ],
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RegisterScreen()),
              ),
              child: const Text("Don’t have an account? Register"),
            ),
          ],
        ),
      ),
    );
  }
}
