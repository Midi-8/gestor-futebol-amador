import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'login_screen.dart';
import '../main.dart'; // Contém a definição da classe MainScreen

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    // Escuta em tempo real o estado de autenticação do Supabase
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = Supabase.instance.client.auth.currentSession;
        
        // Se existir uma sessão ativa, direciona para o MainScreen
        if (session != null) {
          return const MainScreen();
        }
        
        // Caso contrário, apresenta o ecrã de Login
        return const LoginScreen();
      },
    );
  }
}
