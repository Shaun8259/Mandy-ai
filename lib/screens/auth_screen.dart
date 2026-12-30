import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.onAuthenticated});
  final VoidCallback onAuthenticated;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final api = ApiService();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool register = false, busy = false, obscure = true;
  String? error;
  Future<void> submit() async {
    if (email.text.trim().isEmpty ||
        password.text.length < 8 ||
        (register && name.text.trim().isEmpty)) {
      setState(() => error =
          'Enter your details. Password must contain at least 8 characters.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await api.authenticate(
          email: email.text.trim(),
          password: password.text,
          name: register ? name.text.trim() : null);
      if (mounted) widget.onAuthenticated();
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = _authError(e));
    } catch (e) {
      if (mounted)
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> signInWithGoogle() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await api.signInWithGoogle();
      if (mounted) widget.onAuthenticated();
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = _authError(e));
    } catch (e) {
      if (mounted)
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String _authError(FirebaseAuthException error) => switch (error.code) {
        'email-already-in-use' =>
          'An account already exists for this email. Sign in instead.',
        'invalid-email' => 'Enter a valid email address.',
        'weak-password' =>
          'Choose a stronger password with at least 8 characters.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'Email or password is incorrect.',
        'operation-not-allowed' =>
          'This sign-in method is not enabled in Firebase yet.',
        'network-request-failed' =>
          'Could not reach Firebase. Check your internet connection.',
        'account-exists-with-different-credential' =>
          'This email already uses another sign-in method. Use that method to continue.',
        _ => error.message ?? 'Sign-in failed. Please try again.',
      };
  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: SafeArea(
          child: Center(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(children: [
                    Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: pink),
                            boxShadow: [
                              BoxShadow(
                                  color: pink.withOpacity(.25), blurRadius: 28)
                            ]),
                        child: ClipOval(
                            child: Image.asset(
                                'assets/images/mandy_original.webp',
                                width: 112,
                                height: 112,
                                fit: BoxFit.cover,
                                alignment: const Alignment(0, -.82)))),
                    const SizedBox(height: 20),
                    Text('MANDY AI',
                        style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: softPink,
                            letterSpacing: 2)),
                    const Text('Your Voice. Your Companion. Your MANDY.',
                        style: TextStyle(color: Colors.white60, fontSize: 12)),
                    const SizedBox(height: 30),
                    Text(register ? 'Create your account' : 'Welcome back',
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 18),
                    if (register) ...[
                      TextField(
                          controller: name,
                          decoration: const InputDecoration(
                              labelText: 'Your name',
                              prefixIcon: Icon(Icons.person_outline))),
                      const SizedBox(height: 12)
                    ],
                    TextField(
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.email_outlined))),
                    const SizedBox(height: 12),
                    TextField(
                        controller: password,
                        obscureText: obscure,
                        decoration: InputDecoration(
                            labelText: 'Password (8+ characters)',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                                onPressed: () =>
                                    setState(() => obscure = !obscure),
                                icon: Icon(obscure
                                    ? Icons.visibility
                                    : Icons.visibility_off)))),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(error!,
                          style: const TextStyle(color: Colors.redAccent))
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                            onPressed: busy ? null : submit,
                            child: Text(busy
                                ? 'Please wait…'
                                : register
                                    ? 'Create account'
                                    : 'Sign in'))),
                    const SizedBox(height: 10),
                    SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: OutlinedButton.icon(
                            onPressed: busy ? null : signInWithGoogle,
                            icon: const Icon(Icons.g_mobiledata_rounded,
                                size: 27),
                            label: const Text('Continue with Google'))),
                    const SizedBox(height: 5),
                    const Text(
                        'Sign in with Google or use your email and password.',
                        style: TextStyle(color: Colors.white54, fontSize: 11)),
                    TextButton(
                        onPressed: () => setState(() {
                              register = !register;
                              error = null;
                            }),
                        child: Text(register
                            ? 'Already have an account? Sign in'
                            : 'New to MANDY? Create an account')),
                    const SizedBox(height: 8),
                    const Text(
                        'Your account and saved memories are private to you.',
                        style: TextStyle(color: Colors.white54, fontSize: 11),
                        textAlign: TextAlign.center),
                  ])))));
}
