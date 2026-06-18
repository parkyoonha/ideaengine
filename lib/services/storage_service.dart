import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/board_card.dart';

class StorageService {
  static const _apiKeyKey = 'openai_api_key';
  static const _modelKey = 'openai_model';
  static const _userIndustriesKey = 'user_industries_v1';
  static const _userPsychologiesKey = 'user_psychologies_v1';
  static const _memosKey = 'user_memos_v1';
  static const _themeModeKey = 'theme_mode_v1';
  static const _defaultModel = 'gpt-4o';

  Future<List<String>> getMemos() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_memosKey) ?? <String>[];
  }

  Future<void> setMemos(List<String> memos) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_memosKey, memos);
  }

  static const _chipDecompKey = 'chip_decompositions_v1';

  Future<Map<String, ChipDecomposition>> getChipDecompositions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_chipDecompKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final result = <String, ChipDecomposition>{};
      decoded.forEach((k, v) {
        if (k is String && v is Map) {
          final d = ChipDecomposition.fromJson(Map<String, dynamic>.from(v));
          if (d != null) result[k] = d;
        }
      });
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> setChipDecompositions(
      Map<String, ChipDecomposition> map) async {
    final prefs = await SharedPreferences.getInstance();
    final serialized = <String, dynamic>{};
    map.forEach((k, v) => serialized[k] = v.toJson());
    await prefs.setString(_chipDecompKey, jsonEncode(serialized));
  }

  static const _topicDecompKey = 'topic_decompositions_v1';

  Future<Map<String, TopicDecomposition>> getTopicDecompositions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_topicDecompKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final result = <String, TopicDecomposition>{};
      decoded.forEach((k, v) {
        if (k is String && v is Map) {
          final d = TopicDecomposition.fromJson(Map<String, dynamic>.from(v));
          if (d != null) result[k] = d;
        }
      });
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> setTopicDecompositions(
      Map<String, TopicDecomposition> map) async {
    final prefs = await SharedPreferences.getInstance();
    final serialized = <String, dynamic>{};
    map.forEach((k, v) => serialized[k] = v.toJson());
    await prefs.setString(_topicDecompKey, jsonEncode(serialized));
  }

  Future<ThemeMode> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    switch (prefs.getString(_themeModeKey)) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    switch (mode) {
      case ThemeMode.light:
        await prefs.setString(_themeModeKey, 'light');
      case ThemeMode.dark:
        await prefs.setString(_themeModeKey, 'dark');
      case ThemeMode.system:
        await prefs.remove(_themeModeKey);
    }
  }

  static const List<String> availableModels = [
    'gpt-4o',
    'gpt-4o-mini',
    'gpt-4-turbo',
    'gpt-4',
    'gpt-3.5-turbo',
    'o1-mini',
    'o1-preview',
  ];

  Future<List<String>> getUserIndustries() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_userIndustriesKey) ?? <String>[];
  }

  Future<void> setUserIndustries(List<String> values) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_userIndustriesKey, values);
  }

  Future<List<String>> getUserPsychologies() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_userPsychologiesKey) ?? <String>[];
  }

  Future<void> setUserPsychologies(List<String> values) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_userPsychologiesKey, values);
  }

  Future<String?> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString(_apiKeyKey);
    if (key == null || key.isEmpty) return null;
    return key;
  }

  Future<void> setApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiKeyKey, key.trim());
  }

  Future<void> clearApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_apiKeyKey);
  }

  Future<String> getModel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_modelKey) ?? _defaultModel;
  }

  Future<void> setModel(String model) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_modelKey, model);
  }
}
