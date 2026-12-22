import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'login_screen.dart';
import 'vehicles_screen.dart';

/// Aiguillage : pas de session -> connexion, sinon -> mes véhicules.
/// Le flux `onAuthStateChange` reconstruit l'écran à chaque
/// connexion ou déconnexion.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = auth.currentSession;
        return session == null ? const LoginScreen() : const VehiclesScreen();
      },
    );
  }
}
