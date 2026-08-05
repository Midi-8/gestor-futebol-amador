import 'package:flutter_test/flutter_test.dart';
import 'package:gestor_futebol/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUp(() async {
    // Inicializar os valores mock do SharedPreferences
    SharedPreferences.setMockInitialValues({});
    
    // Carregar variáveis de ambiente do ficheiro .env
    await dotenv.load(fileName: ".env");
    
    // Inicializar Supabase para evitar erros de uninitialized instance
    await Supabase.initialize(
      url: dotenv.env['SUPABASE_URL']!,
      // ignore: deprecated_member_use
      anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
    );
  });

  testWidgets('Gestor Futebol smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const GestorFutebolApp());
    
    // Aguardar o carregamento assíncrono terminar
    await tester.pumpAndSettle();

    // Visto que não há sessão ativa, a aplicação deve abrir no ecrã de Login
    expect(find.text('Gestor Futebol'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Registe-se aqui'), findsOneWidget);
  });
}
