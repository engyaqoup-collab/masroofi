import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class MasroofiSnapshot {
  final AppSettings settings;
  final List<TransactionModel> transactions;
  final List<SavingsGoal> goals;
  final List<VoiceNote> voiceNotes;
  final List<SimpleAlarm> alarms;
  final bool initialized;

  const MasroofiSnapshot({
    required this.settings,
    required this.transactions,
    required this.goals,
    required this.voiceNotes,
    required this.alarms,
    required this.initialized,
  });

  Map<String, dynamic> toJson() => {
        'version': 2,
        'exportedAt': DateTime.now().toIso8601String(),
        'settings': settings.toJson(),
        'transactions': transactions.map((e) => e.toJson()).toList(),
        'goals': goals.map((e) => e.toJson()).toList(),
        'voiceNotes': voiceNotes.map((e) => e.toJson()).toList(),
        'alarms': alarms.map((e) => e.toJson()).toList(),
      };
}

class StorageService {
  static const _kSettings = 'masroofi_settings_v1';
  static const _kTransactions = 'masroofi_transactions_v1';
  static const _kGoals = 'masroofi_goals_v1';
  static const _kVoiceNotes = 'masroofi_voice_notes_v1';
  static const _kAlarms = 'masroofi_alarms_v2';
  static const _kInitialized = 'masroofi_initialized_v1';

  Future<MasroofiSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();
    final initialized = prefs.getBool(_kInitialized) ?? false;

    AppSettings settings = const AppSettings();
    final settingsRaw = prefs.getString(_kSettings);
    if (settingsRaw != null && settingsRaw.isNotEmpty) {
      try {
        settings = AppSettings.fromJson(
          jsonDecode(settingsRaw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    final transactions = <TransactionModel>[];
    final txRaw = prefs.getString(_kTransactions);
    if (txRaw != null && txRaw.isNotEmpty) {
      try {
        final list = jsonDecode(txRaw) as List<dynamic>;
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            transactions.add(TransactionModel.fromJson(item));
          }
        }
      } catch (_) {}
    }

    final goals = <SavingsGoal>[];
    final goalsRaw = prefs.getString(_kGoals);
    if (goalsRaw != null && goalsRaw.isNotEmpty) {
      try {
        final list = jsonDecode(goalsRaw) as List<dynamic>;
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            goals.add(SavingsGoal.fromJson(item));
          }
        }
      } catch (_) {}
    }

    final voiceNotes = <VoiceNote>[];
    final voiceRaw = prefs.getString(_kVoiceNotes);
    if (voiceRaw != null && voiceRaw.isNotEmpty) {
      try {
        final list = jsonDecode(voiceRaw) as List<dynamic>;
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            voiceNotes.add(VoiceNote.fromJson(item));
          }
        }
      } catch (_) {}
    }

    final alarms = <SimpleAlarm>[];
    final alarmsRaw = prefs.getString(_kAlarms);
    if (alarmsRaw != null && alarmsRaw.isNotEmpty) {
      try {
        final list = jsonDecode(alarmsRaw) as List<dynamic>;
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            alarms.add(SimpleAlarm.fromJson(item));
          }
        }
      } catch (_) {}
    }

    return MasroofiSnapshot(
      settings: settings,
      transactions: transactions,
      goals: goals,
      voiceNotes: voiceNotes,
      alarms: alarms,
      initialized: initialized,
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSettings, jsonEncode(settings.toJson()));
    await prefs.setBool(_kInitialized, true);
  }

  Future<void> saveTransactions(List<TransactionModel> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kTransactions,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
    await prefs.setBool(_kInitialized, true);
  }

  Future<void> saveGoals(List<SavingsGoal> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kGoals,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
    await prefs.setBool(_kInitialized, true);
  }

  Future<void> saveVoiceNotes(List<VoiceNote> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kVoiceNotes,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
    await prefs.setBool(_kInitialized, true);
  }

  Future<void> saveAlarms(List<SimpleAlarm> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kAlarms,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
    await prefs.setBool(_kInitialized, true);
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTransactions);
    await prefs.remove(_kGoals);
    await prefs.remove(_kVoiceNotes);
    await prefs.setBool(_kInitialized, true);
  }

  Future<void> resetAccount() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSettings);
    await prefs.remove(_kTransactions);
    await prefs.remove(_kGoals);
    await prefs.remove(_kVoiceNotes);
    await prefs.remove(_kAlarms);
    await prefs.remove(_kInitialized);
  }
}
