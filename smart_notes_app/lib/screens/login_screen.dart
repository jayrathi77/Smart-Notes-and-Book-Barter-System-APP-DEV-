import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/user.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLogin = true;
  bool _isLoading = false;

  void _submit() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter valid email and password')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final auth = Provider.of<AuthService>(context, listen: false);
    final firestore = Provider.of<FirestoreService>(context, listen: false);
    
    try {
      if (_isLogin) {
        final user = await auth.signInWithEmail(_emailController.text.trim(), _passwordController.text.trim());
        if (user == null) {
          throw Exception('Unable to login. Please try again.');
        }
      } else {
        final user = await auth.signUpWithEmail(_emailController.text.trim(), _passwordController.text.trim());
        if (user != null) {
          await firestore.createUser(
            AppUser(
              id: user.id,
              name: _nameController.text.isEmpty ? 'User' : _nameController.text,
              email: user.email ?? _emailController.text.trim(),
            ),
          );
        }
      }
      if (!mounted) return;
      setState(() => _isLoading = false);
      _openHome();
    } catch (e) {
      final raw = e.toString();
      if (raw.contains('operation-not-allowed')) {
        if (!mounted) return;
        _openHome();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Demo mode opened. Enable authentication for full features.'),
          ),
        );
        return;
      }
      if (mounted) {
        _openHome();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Auth issue detected. Opened app in demo mode. ${_friendlyError(e)}')),
      );
    } finally {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _friendlyError(Object error) {
    final raw = error.toString();
    if (raw.contains('invalid-credential')) {
      return 'Invalid email or password.';
    }
    if (raw.contains('user-not-found')) {
      return 'No account found with this email.';
    }
    if (raw.contains('wrong-password')) {
      return 'Incorrect password.';
    }
    if (raw.contains('network-request-failed')) {
      return 'Network issue. Check internet and try again.';
    }
    if (raw.contains('operation-not-allowed')) {
      return 'Selected sign-in method is disabled.';
    }
    return 'Login failed: $raw';
  }

  Future<void> _continueAsGuest() async {
    setState(() => _isLoading = true);
    try {
      final auth = Provider.of<AuthService>(context, listen: false);
      final firestore = Provider.of<FirestoreService>(context, listen: false);
      final user = await auth.signInAnonymously();
      if (user == null) {
        throw Exception('Guest login failed');
      }
      final existing = await firestore.getUser(user.id);
      if (existing == null) {
        await firestore.createUser(
          AppUser(
            id: user.id,
            name: 'Guest User',
            email: 'guest@local.app',
          ),
        );
      }
      if (!mounted) return;
      _openHome();
    } catch (e) {
      final raw = e.toString();
      // If auth providers are disabled, allow read-only demo access.
      if (raw.contains('operation-not-allowed')) {
        if (!mounted) return;
        _openHome();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Demo mode opened. Enable authentication for full features.'),
          ),
        );
        return;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_friendlyError(e))),
      );
    } finally {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _openHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF0EEFF), Color(0xFFF6F7FF), Color(0xFFEAF1FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isLogin ? 'Welcome back' : 'Create your account',
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Smart Notes & Book Barter for your campus',
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 20),
                        if (!_isLogin)
                          TextFormField(
                            controller: _nameController,
                            decoration: const InputDecoration(labelText: 'Full name'),
                            validator: (v) {
                              if (_isLogin) return null;
                              return (v == null || v.trim().isEmpty) ? 'Name required' : null;
                            },
                          ),
                        if (!_isLogin) const SizedBox(height: 12),
                        TextFormField(
                          controller: _emailController,
                          decoration: const InputDecoration(labelText: 'College email'),
                          validator: (v) => (v == null || !v.contains('@')) ? 'Valid email required' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passwordController,
                          decoration: const InputDecoration(labelText: 'Password'),
                          obscureText: true,
                          validator: (v) => (v == null || v.length < 6) ? 'Minimum 6 characters' : null,
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _isLoading ? null : _submit,
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Text(_isLogin ? 'Login' : 'Sign Up'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _isLoading ? null : _continueAsGuest,
                            icon: const Icon(Icons.person_outline_rounded),
                            label: const Text('Continue as Guest'),
                          ),
                        ),
                        TextButton(
                          onPressed: _isLoading ? null : () => setState(() => _isLogin = !_isLogin),
                          child: Text(_isLogin ? 'Create account' : 'Already have account? Login'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}