import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; // Importação do dotenv
import 'models/jogador.dart';
import 'models/presenca.dart';
import 'models/convocatoria.dart';
import 'models/estatisticas_jogador.dart';
import 'screens/dashboard_screen.dart';
import 'screens/plantel_screen.dart';
import 'screens/treinos_screen.dart';
import 'screens/jogos_screen.dart';
import 'screens/presencas_screen.dart';
import 'screens/convocatorias_screen.dart';
import 'screens/estatisticas_screen.dart';
import 'screens/auth_gate.dart'; // Importação do AuthGate
import 'services/storage_service.dart';
import 'services/app_repository.dart';

void main() async {
  // Garantir a inicialização dos bindings do Flutter
  WidgetsFlutterBinding.ensureInitialized();
  
  // Carregar variáveis de ambiente do ficheiro .env
  await dotenv.load(fileName: ".env");

  // Inicializar o Supabase através do AppRepository
  final repository = AppRepository();
  await repository.initializeSupabase();

  runApp(const GestorFutebolApp());
}

class GestorFutebolApp extends StatelessWidget {
  const GestorFutebolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gestor Futebol',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00A86B), // Verde futebol/esmeralda
          brightness: Brightness.light,
        ),
      ),
      // AuthGate decide se abre o LoginScreen ou o MainScreen
      home: const AuthGate(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  bool _isLoading = true;
  final StorageService _storageService = StorageService();
  final AppRepository _appRepository = AppRepository();

  // Lista inicial de jogadores fictícios (dados padrão)
  static const List<Jogador> _jogadoresPadrao = [
    Jogador(
      nome: 'João Silva',
      posicao: 'Guarda-redes',
      numero: 1,
      status: 'Titular',
      statusColor: Colors.green,
    ),
    Jogador(
      nome: 'Pedro Santos',
      posicao: 'Defesa Central',
      numero: 4,
      status: 'Titular',
      statusColor: Colors.green,
    ),
    Jogador(
      nome: 'Miguel Marques',
      posicao: 'Médio Centro',
      numero: 8,
      status: 'Titular',
      statusColor: Colors.green,
    ),
    Jogador(
      nome: 'André Costa',
      posicao: 'Extremo Esquerdo',
      numero: 10,
      status: 'Lesionado',
      statusColor: Colors.red,
    ),
    Jogador(
      nome: 'Ricardo Pereira',
      posicao: 'Ponta de Lança',
      numero: 9,
      status: 'Titular',
      statusColor: Colors.green,
    ),
  ];

  // Estado mantido em memória no MainScreen
  List<Presenca> _presencas = [];
  List<Convocatoria> _convocatorias = [];
  List<EstatisticasJogador> _estatisticas = [];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  // Carregar dados guardados no SharedPreferences
  Future<void> _loadInitialData() async {
    try {
      // Carregar autenticação ativa do utilizador e descarregar o perfil dele
      await _appRepository.loadCurrentUserProfile();
      await _appRepository.getClubes();
      await _appRepository.getEquipas();
      await _appRepository.getUtilizadores();

      // 1. Carregar convocatórias
      final savedConvocatorias = await _storageService.loadConvocatorias();
      if (savedConvocatorias != null) {
        _convocatorias = savedConvocatorias;
      }

      // 2. Carregar estatísticas
      final savedStats = await _storageService.loadEstatisticas();
      if (savedStats != null && savedStats.isNotEmpty) {
        _estatisticas = savedStats;
      } else {
        _estatisticas = _jogadoresPadrao.map((j) {
          return EstatisticasJogador(jogadorId: j.numero.toString());
        }).toList();
      }

      // 3. Carregar presenças
      final savedPresencas = await _storageService.loadPresencas();
      if (savedPresencas != null && savedPresencas.isNotEmpty) {
        setState(() {
          _presencas = savedPresencas;
          _isLoading = false;
        });
        return;
      }

      // 4. Se não houver presenças, tenta carregar jogadores
      final savedJogadores = await _storageService.loadJogadores();
      if (savedJogadores != null && savedJogadores.isNotEmpty) {
        setState(() {
          _presencas = savedJogadores.map((jogador) {
            return Presenca(
              jogador: jogador,
              presente: jogador.status != 'Lesionado',
            );
          }).toList();
          _isLoading = false;
        });
        return;
      }

      // 5. Se nenhum dado for encontrado, utiliza os dados fictícios iniciais
      setState(() {
        _presencas = _jogadoresPadrao.map((jogador) {
          return Presenca(
            jogador: jogador,
            presente: jogador.status != 'Lesionado',
          );
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Erro ao inicializar dados: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Guardar automaticamente no SharedPreferences e mostrar SnackBar
  Future<void> _saveData() async {
    final successPresencas = await _storageService.savePresencas(_presencas);
    final successJogadores = await _storageService.saveJogadores(
      _presencas.map((p) => p.jogador).toList(),
    );
    final successConvocatorias = await _storageService.saveConvocatorias(_convocatorias);
    final successStats = await _storageService.saveEstatisticas(_estatisticas);

    if ((successPresencas || successJogadores || successConvocatorias || successStats) && mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Dados guardados com sucesso'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _onPresencaChanged(int index, bool value) {
    setState(() {
      _presencas[index] = _presencas[index].copyWith(presente: value);
    });
    _saveData();
  }

  void _onConvocatoriaCreated(Convocatoria convocatoria) {
    setState(() {
      _convocatorias.add(convocatoria);
    });
    _saveData();
  }

  void _onStatChanged(String jogadorId, String statType, int newValue) {
    setState(() {
      final index = _estatisticas.indexWhere((e) => e.jogadorId == jogadorId);
      if (index != -1) {
        final current = _estatisticas[index];
        EstatisticasJogador updated = current;
        switch (statType) {
          case 'jogos':
            updated = current.copyWith(jogos: newValue);
            break;
          case 'golos':
            updated = current.copyWith(golos: newValue);
            break;
          case 'assistencias':
            updated = current.copyWith(assistencias: newValue);
            break;
          case 'amarelos':
            updated = current.copyWith(amarelos: newValue);
            break;
          case 'vermelhos':
            updated = current.copyWith(vermelhos: newValue);
            break;
          case 'minutos':
            updated = current.copyWith(minutos: newValue);
            break;
        }
        _estatisticas[index] = updated;
      }
    });
    _saveData();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final List<Jogador> plantelCompleto = _presencas.map((p) => p.jogador).toList();

    // Ecrãs a serem exibidos com passagem de dados reativos
    final List<Widget> screens = [
      DashboardScreen(
        presencas: _presencas,
        convocatorias: _convocatorias,
        estatisticas: _estatisticas,
      ),
      const PlantelScreen(),
      const TreinosScreen(),
      const JogosScreen(),
      PresencasScreen(
        presencas: _presencas,
        onPresencaChanged: _onPresencaChanged,
      ),
      ConvocatoriasScreen(
        convocatorias: _convocatorias,
        plantel: plantelCompleto,
        onConvocatoriaCreated: _onConvocatoriaCreated,
      ),
      EstatisticasScreen(
        plantel: plantelCompleto,
        estatisticas: _estatisticas,
        onStatChanged: _onStatChanged,
      ),
    ];

    return Scaffold(
      body: screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Plantel',
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center),
            selectedIcon: Icon(Icons.fitness_center),
            label: 'Treinos',
          ),
          NavigationDestination(
            icon: Icon(Icons.sports_soccer),
            selectedIcon: Icon(Icons.sports_soccer),
            label: 'Jogos',
          ),
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline),
            selectedIcon: Icon(Icons.check_circle),
            label: 'Presenças',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Convocatórias',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Estatísticas',
          ),
        ],
      ),
    );
  }
}