import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../provider/user_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = LocalAuthentication();
  final _secureStorage = const FlutterSecureStorage();
  bool _fingerprintEnabled = false;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _loadFingerprintSetting();
  }

  Future<void> _loadFingerprintSetting() async {
    final value = await _secureStorage.read(key: 'fingerprintEnabled');
    setState(() {
      _fingerprintEnabled = value == 'true';
      _checking = false;
    });
  }

  Future<void> _toggleFingerprint(bool newValue) async {
    if (newValue) {
      // Ask for fingerprint verification before enabling
      bool canCheck = await _auth.canCheckBiometrics;
      if (!canCheck) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Biometric authentication not available'),
          ),
        );
        return;
      }

      bool authenticated = await _auth.authenticate(
        localizedReason: 'Verify your fingerprint to enable fingerprint login',
        options: const AuthenticationOptions(biometricOnly: true),
      );

      if (authenticated) {
        await _secureStorage.write(key: 'fingerprintEnabled', value: 'true');
        setState(() => _fingerprintEnabled = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fingerprint login enabled')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fingerprint verification failed')),
        );
      }
    } else {
      // Disable fingerprint login
      await _secureStorage.write(key: 'fingerprintEnabled', value: 'false');
      setState(() => _fingerprintEnabled = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fingerprint login disabled')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final user = userProvider.userData;

    if (_checking) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: user == null
          ? const Center(child: Text('No user data found'))
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Name: ${user['name']}'),
                  Text('Email: ${user['email']}'),
                  const SizedBox(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Enable Fingerprint Login',
                        style: TextStyle(fontSize: 16),
                      ),
                      Switch(
                        value: _fingerprintEnabled,
                        onChanged: _toggleFingerprint,
                        activeColor: Colors.blueAccent,
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  ElevatedButton(
                    onPressed: () {
                      userProvider.logout();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                    ),
                    child: const Text('Logout'),
                  ),
                ],
              ),
            ),
    );
  }
}
