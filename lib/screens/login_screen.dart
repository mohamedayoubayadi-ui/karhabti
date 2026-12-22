import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _inscription = false;
  bool _chargement = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    final email = _email.text.trim();
    final motDePasse = _password.text;
    if (!email.contains('@') || motDePasse.length < 6) {
      setState(() => _message =
          'E-mail invalide ou mot de passe trop court (6 caractères minimum).');
      return;
    }
    setState(() {
      _chargement = true;
      _message = null;
    });
    final auth = Supabase.instance.client.auth;
    try {
      if (_inscription) {
        final res = await auth.signUp(email: email, password: motDePasse);
        if (res.session == null && mounted) {
          setState(() => _message =
              'Compte créé. Vérifiez votre e-mail pour le confirmer.');
        }
      } else {
        // En cas de succès, AuthGate affiche automatiquement l'écran suivant.
        await auth.signInWithPassword(email: email, password: motDePasse);
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _message = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Connexion impossible. Vérifiez le réseau.');
      }
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 38,
                    backgroundColor: AppColors.teal,
                    child: Icon(Icons.directions_car,
                        color: Colors.white, size: 36),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Karhabti',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                  const Text(
                    'Votre voiture, bien suivie.',
                    style: TextStyle(color: AppColors.slate),
                  ),
                  const SizedBox(height: 24),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Connexion')),
                      ButtonSegment(value: true, label: Text('Inscription')),
                    ],
                    selected: {_inscription},
                    onSelectionChanged: (s) =>
                        setState(() => _inscription = s.first),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: champ('E-mail'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: champ('Mot de passe'),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(_message!,
                        style: const TextStyle(color: AppColors.red)),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _chargement ? null : _valider,
                    child: Text(
                      _inscription ? 'Créer mon compte' : 'Se connecter',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
