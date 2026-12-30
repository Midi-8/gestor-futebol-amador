import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/career_state.dart';

/// Serviço de persistência local com:
/// - Suporte a 3 slots de carreira independentes (Slot 0 retrocompatível com save v1/v2!)
/// - Envelope versionado com checksum FNV-1a 32-bit contra corrupção/adulteração
/// - Backup automático da última gravação válida por slot com recuperação transparente
/// - Exportar / Importar código portátil de backup (prefixo DFC2: em Base64Url)
class SaveService {
  static const int maxSlots = 3;
  static const String _legacySlot0Key = 'distrital_fc_career_v1';
  static const String _legacySlot0BackupKey = 'distrital_fc_career_backup_v1';
  static const int _schemaVersion = 2;
  static const String _exportPrefix = 'DFC2:';

  static SharedPreferences? _cachedPrefs;

  static String _keyForSlot(int slot) =>
      slot == 0 ? _legacySlot0Key : 'distrital_fc_career_slot_${slot}_v1';

  static String _backupKeyForSlot(int slot) => slot == 0
      ? _legacySlot0BackupKey
      : 'distrital_fc_career_slot_${slot}_backup_v1';

  Future<SharedPreferences> _getPrefs() async {
    return _cachedPrefs ??= await SharedPreferences.getInstance();
  }

  /// Limpa cache em memória (útil para testes isolados)
  static void resetCacheForTests() {
    _cachedPrefs = null;
  }

  /// Checksum rápido FNV-1a 32-bit (UTF-16 code units, determinístico)
  static String _computeChecksum(String payload) {
    int hash = 0x811c9dc5;
    for (int i = 0; i < payload.length; i++) {
      hash ^= payload.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  String _encodeEnvelope(CareerState state) {
    final dataJson = jsonEncode(state.toJson());
    return jsonEncode({
      'v': _schemaVersion,
      'h': _computeChecksum(dataJson),
      'd': dataJson,
    });
  }

  Future<bool> hasSavedCareer({int slot = 0}) async {
    final prefs = await _getPrefs();
    return prefs.containsKey(_keyForSlot(slot)) ||
        prefs.containsKey(_backupKeyForSlot(slot));
  }

  Future<void> saveCareer(CareerState state, {int slot = 0}) async {
    try {
      final prefs = await _getPrefs();
      final key = _keyForSlot(slot);
      final backupKey = _backupKeyForSlot(slot);
      final envelope = _encodeEnvelope(state);

      final previous = prefs.getString(key);
      if (previous != null && previous.isNotEmpty) {
        await prefs.setString(backupKey, previous);
      }
      await prefs.setString(key, envelope);
    } catch (_) {
      // Falha de quota ou storage não deve crashar o jogo em runtime
    }
  }

  CareerState? _tryDecode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;

      // Envelope v2 com verificação de integridade
      if (decoded.containsKey('v') &&
          decoded.containsKey('h') &&
          decoded.containsKey('d')) {
        final payload = decoded['d'] as String?;
        final storedHash = decoded['h'] as String?;
        if (payload == null || storedHash == null) return null;
        if (_computeChecksum(payload) != storedHash) {
          return null; // Corrupção ou adulteração detetada!
        }
        final inner = jsonDecode(payload) as Map<String, dynamic>;
        return CareerState.fromJson(inner);
      }

      // Retrocompatibilidade com save v1
      return CareerState.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<CareerState?> loadCareer({int slot = 0}) async {
    final prefs = await _getPrefs();
    final key = _keyForSlot(slot);
    final backupKey = _backupKeyForSlot(slot);
    final primary = _tryDecode(prefs.getString(key));
    if (primary != null) return primary;

    // Recuperação automática a partir do backup se o save principal corrompeu
    final backupRaw = prefs.getString(backupKey);
    final backup = _tryDecode(backupRaw);
    if (backup != null && backupRaw != null) {
      await prefs.setString(key, backupRaw);
      return backup;
    }
    return null;
  }

  /// Carrega todos os 3 slots (null se vazio)
  Future<List<CareerState?>> loadAllSlots() async {
    final list = <CareerState?>[];
    for (int i = 0; i < maxSlots; i++) {
      list.add(await loadCareer(slot: i));
    }
    return list;
  }

  Future<void> deleteCareer({int slot = 0}) async {
    final prefs = await _getPrefs();
    await prefs.remove(_keyForSlot(slot));
    await prefs.remove(_backupKeyForSlot(slot));
  }

  /// Exporta a carreira para um código portátil com verificação de integridade
  String exportCareerCode(CareerState state) {
    final envelope = _encodeEnvelope(state);
    final encoded = base64Url.encode(utf8.encode(envelope));
    return '$_exportPrefix$encoded';
  }

  /// Importa e valida um código portátil exportado (devolve null se inválido/adulterado)
  CareerState? importCareerCode(String rawCode) {
    final cleaned = rawCode.trim();
    if (!cleaned.startsWith(_exportPrefix)) return null;
    try {
      final b64 = cleaned.substring(_exportPrefix.length).replaceAll(RegExp(r'\s+'), '');
      final decodedJson = utf8.decode(base64Url.decode(b64));
      return _tryDecode(decodedJson);
    } catch (_) {
      return null;
    }
  }
}
