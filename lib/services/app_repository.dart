import '../models/clube.dart';
import '../models/equipa.dart';
import '../models/utilizador.dart';
import '../models/perfil_utilizador.dart';
import 'storage_service.dart';
import 'supabase_service.dart'; // Importação do SupabaseService

/// Repositório Central de Dados
/// 
/// Responsável por gerir o acesso aos dados da aplicação.
/// 
/// [Futura integração Supabase] -> Agora INTEGRADO! Centraliza todas as chamadas
/// de persistência local e encaminha ações de autenticação para o SupabaseService.
class AppRepository {
  final StorageService _storageService = StorageService();
  final SupabaseService _supabaseService = SupabaseService();

  // Guardar utilizador autenticado em memória
  Utilizador? _currentUserProfile;

  // Obter perfil do utilizador atualmente logado
  Utilizador? get currentUserProfile => _currentUserProfile;

  // ==========================================
  // METODOS DE AUTENTICAÇÃO (SUPABASE)
  // ==========================================

  // Inicializar Supabase através do serviço
  Future<void> initializeSupabase() async {
    await _supabaseService.initialize();
  }

  // Registar utilizador no Auth e Perfil no Database
  Future<void> register({
    required String email,
    required String password,
    required String nome,
  }) async {
    await _supabaseService.signUp(
      email: email,
      password: password,
      nome: nome,
    );
  }

  // Efetuar Login no Supabase Auth e carregar perfil
  Future<void> login({
    required String email,
    required String password,
  }) async {
    await _supabaseService.signIn(
      email: email,
      password: password,
    );
    // Carregar o perfil do utilizador logado para memória
    _currentUserProfile = await _supabaseService.getCurrentUserProfile();
  }

  // Terminar sessão no Supabase Auth e limpar cache local
  Future<void> logout() async {
    await _supabaseService.signOut();
    _currentUserProfile = null;
  }

  // Carregar o perfil atual do utilizador autenticado
  Future<Utilizador?> loadCurrentUserProfile() async {
    _currentUserProfile = await _supabaseService.getCurrentUserProfile();
    return _currentUserProfile;
  }

  // Verificar se há uma sessão ativa
  bool hasActiveSession() {
    return _supabaseService.getCurrentSession() != null;
  }

  // ==========================================
  // METODOS DE DADOS EXISTENTES (MOCK/LOCAL)
  // ==========================================

  // Obter Clubes
  // [RLS futura] - Tabelas remotas terão RLS ativadas para restringir por clubeId/equipaId
  Future<List<Clube>> getClubes() async {
    final cached = await _storageService.loadClubes();
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }
    
    // Dados mockados iniciais
    final mockClubes = [
      Clube(
        id: 'clube_cd_aves',
        nome: 'Clube Desportivo das Aves',
        cidade: 'Vila das Aves',
        dataCriacao: DateTime(1930, 11, 12),
      ),
    ];
    await _storageService.saveClubes(mockClubes);
    return mockClubes;
  }

  // Guardar Clube
  Future<void> saveClube(Clube clube) async {
    final list = await getClubes();
    final index = list.indexWhere((c) => c.id == clube.id);
    if (index != -1) {
      list[index] = clube;
    } else {
      list.add(clube);
    }
    await _storageService.saveClubes(list);
  }

  // Obter Equipas
  Future<List<Equipa>> getEquipas() async {
    final cached = await _storageService.loadEquipas();
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }

    final mockEquipas = [
      const Equipa(
        id: 'equipa_seniores',
        nome: 'Seniores',
        escalao: 'Sénior',
        clubeId: 'clube_cd_aves',
      ),
      const Equipa(
        id: 'equipa_sub23',
        nome: 'Sub23',
        escalao: 'Sub-23',
        clubeId: 'clube_cd_aves',
      ),
    ];
    await _storageService.saveEquipas(mockEquipas);
    return mockEquipas;
  }

  // Guardar Equipa
  Future<void> saveEquipa(Equipa equipa) async {
    final list = await getEquipas();
    final index = list.indexWhere((e) => e.id == equipa.id);
    if (index != -1) {
      list[index] = equipa;
    } else {
      list.add(equipa);
    }
    await _storageService.saveEquipas(list);
  }

  // Obter Utilizadores do Plantel
  Future<List<Utilizador>> getUtilizadores() async {
    final cached = await _storageService.loadUtilizadores();
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }

    final mockUtilizadores = [
      const Utilizador(
        id: 'user_joao_martins',
        nome: 'João Martins',
        email: 'joao.martins@cdaves.pt',
        perfil: PerfilUtilizador.presidente,
        equipaId: 'equipa_seniores',
      ),
      const Utilizador(
        id: 'user_miguel_costa',
        nome: 'Miguel Costa',
        email: 'miguel.costa@cdaves.pt',
        perfil: PerfilUtilizador.treinador,
        equipaId: 'equipa_seniores',
      ),
      const Utilizador(
        id: 'user_pedro_silva',
        nome: 'Pedro Silva',
        email: 'pedro.silva@cdaves.pt',
        perfil: PerfilUtilizador.diretor,
        equipaId: 'equipa_seniores',
      ),
      // Exemplos de Jogadores
      const Utilizador(
        id: 'user_joao_silva',
        nome: 'João Silva',
        email: 'joao.silva@cdaves.pt',
        perfil: PerfilUtilizador.jogador,
        equipaId: 'equipa_seniores',
      ),
      const Utilizador(
        id: 'user_pedro_santos',
        nome: 'Pedro Santos',
        email: 'pedro.santos@cdaves.pt',
        perfil: PerfilUtilizador.jogador,
        equipaId: 'equipa_seniores',
      ),
      const Utilizador(
        id: 'user_miguel_marques',
        nome: 'Miguel Marques',
        email: 'miguel.marques@cdaves.pt',
        perfil: PerfilUtilizador.jogador,
        equipaId: 'equipa_seniores',
      ),
      const Utilizador(
        id: 'user_andre_costa',
        nome: 'André Costa',
        email: 'andre.costa@cdaves.pt',
        perfil: PerfilUtilizador.jogador,
        equipaId: 'equipa_seniores',
      ),
      const Utilizador(
        id: 'user_ricardo_pereira',
        nome: 'Ricardo Pereira',
        email: 'ricardo.pereira@cdaves.pt',
        perfil: PerfilUtilizador.jogador,
        equipaId: 'equipa_seniores',
      ),
    ];
    await _storageService.saveUtilizadores(mockUtilizadores);
    return mockUtilizadores;
  }

  // Guardar Utilizador
  Future<void> saveUtilizador(Utilizador utilizador) async {
    final list = await getUtilizadores();
    final index = list.indexWhere((u) => u.id == utilizador.id);
    if (index != -1) {
      list[index] = utilizador;
    } else {
      list.add(utilizador);
    }
    await _storageService.saveUtilizadores(list);
  }
}
