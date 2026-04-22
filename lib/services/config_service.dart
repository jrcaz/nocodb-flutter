import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConfigService extends ChangeNotifier {
  String? _baseUrl;
  String? _apiToken;
  String? _baseId;
  bool _isLoaded = false;

  String? get baseUrl => _baseUrl;
  String? get apiToken => _apiToken;
  String? get baseId => _baseId;
  bool get isLoaded => _isLoaded;
  bool get isConfigured => _baseUrl != null && _baseUrl!.isNotEmpty && _apiToken != null && _apiToken!.isNotEmpty;

  Future<void> load() async {
    if (kIsWeb) {
      // On web, use SharedPreferences since flutter_secure_storage is not available
      final prefs = await SharedPreferences.getInstance();
      _baseUrl = prefs.getString('nocodb_base_url');
      _apiToken = prefs.getString('nocodb_api_token');
      _baseId = prefs.getString('nocodb_base_id');
    } else {
      // On mobile, use flutter_secure_storage for better security
      const storage = FlutterSecureStorage();
      _baseUrl = await storage.read(key: 'nocodb_base_url');
      _apiToken = await storage.read(key: 'nocodb_api_token');
      _baseId = await storage.read(key: 'nocodb_base_id');
    }
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> save({
    required String baseUrl,
    required String apiToken,
    String? baseId,
  }) async {
    _baseUrl = baseUrl;
    _apiToken = apiToken;
    _baseId = baseId;

    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('nocodb_base_url', baseUrl);
      await prefs.setString('nocodb_api_token', apiToken);
      if (baseId != null) {
        await prefs.setString('nocodb_base_id', baseId);
      }
    } else {
      const storage = FlutterSecureStorage();
      await storage.write(key: 'nocodb_base_url', value: baseUrl);
      await storage.write(key: 'nocodb_api_token', value: apiToken);
      if (baseId != null) {
        await storage.write(key: 'nocodb_base_id', value: baseId);
      }
    }

    notifyListeners();
  }

  Future<void> clear() async {
    _baseUrl = null;
    _apiToken = null;
    _baseId = null;

    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('nocodb_base_url');
      await prefs.remove('nocodb_api_token');
      await prefs.remove('nocodb_base_id');
    } else {
      const storage = FlutterSecureStorage();
      await storage.delete(key: 'nocodb_base_url');
      await storage.delete(key: 'nocodb_api_token');
      await storage.delete(key: 'nocodb_base_id');
    }

    notifyListeners();
  }
}