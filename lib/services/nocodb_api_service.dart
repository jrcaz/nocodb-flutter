import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'models/nocodb_models.dart';

class NocoDBApiService extends ChangeNotifier {
  String? _baseUrl;
  String? _apiToken;
  String? _baseId; // Default base/project ID
  bool _isConfigured = false;
  bool _isLoading = false;
  String? _error;

  bool get isConfigured => _isConfigured;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void configure({
    required String baseUrl,
    required String apiToken,
    String? baseId,
  }) {
    _baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), '');
    _apiToken = apiToken;
    _baseId = baseId;
    _isConfigured = true;
    _error = null;
    notifyListeners();
  }

  void clearConfig() {
    _baseUrl = null;
    _apiToken = null;
    _baseId = null;
    _isConfigured = false;
    _error = null;
    notifyListeners();
  }

  Map<String, String> get _headers => {
        'xc-token': _apiToken ?? '',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  Uri _uri(String path, [Map<String, String>? queryParams]) {
    final params = queryParams?.map((k, v) => MapEntry(k, v)) ?? <String, String>{};
    return Uri.parse('$_baseUrl$path').replace(queryParameters: params.isEmpty ? null : params);
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _handleError(dynamic e) {
    _error = e.toString();
    _isLoading = false;
    notifyListeners();
  }

  // ─── Base/Project Operations ─────────────────────────────

  /// Get list of bases (projects) the user has access to.
  Future<List<NocoDBBaseInfo>> getBases() async {
    _setLoading(true);
    try {
      // Try the v2 API first
      final response = await http.get(
        _uri('/api/v2/meta/bases'),
        headers: _headers,
      );

      if (response.statusCode != 200) {
        // Fallback: try to use the baseId in the URL directly
        if (_baseId != null) {
          _setLoading(false);
          return [NocoDBBaseInfo(id: _baseId!, title: 'Project')];
        }
        throw Exception('Failed to load bases: ${response.statusCode} ${response.body}');
      }

      final data = jsonDecode(response.body);
      final bases = (data['list'] as List<dynamic>? ?? [])
          .map((b) => NocoDBBaseInfo.fromJson(b as Map<String, dynamic>))
          .toList();

      if (bases.isEmpty && _baseId != null) {
        _setLoading(false);
        return [NocoDBBaseInfo(id: _baseId!, title: 'Project')];
      }

      _setLoading(false);
      return bases;
    } catch (e) {
      if (_baseId != null) {
        _setLoading(false);
        return [NocoDBBaseInfo(id: _baseId!, title: 'Project')];
      }
      _handleError(e);
      rethrow;
    }
  }

  // ─── Table Operations ─────────────────────────────────────

  /// Get all tables in a base/project.
  Future<List<NocoDBTable>> getTables(String baseId) async {
    _setLoading(true);
    try {
      final response = await http.get(
        _uri('/api/v2/meta/bases/$baseId/tables'),
        headers: _headers,
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to load tables: ${response.statusCode}');
      }

      final data = jsonDecode(response.body);
      final tables = (data['list'] as List<dynamic>? ?? [])
          .map((t) => NocoDBTable.fromJson(t as Map<String, dynamic>))
          .toList();

      _setLoading(false);
      return tables;
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  /// Get the column schema for a specific table.
  Future<List<NocoDBColumn>> getTableColumns(String tableId) async {
    try {
      final response = await http.get(
        _uri('/api/v2/meta/tables/$tableId/columns'),
        headers: _headers,
      );

      if (response.statusCode != 200) {
        // Fallback: get full table metadata
        final tableResponse = await http.get(
          _uri('/api/v2/meta/tables/$tableId'),
          headers: _headers,
        );
        if (tableResponse.statusCode == 200) {
          final table = NocoDBTable.fromJson(
              jsonDecode(tableResponse.body) as Map<String, dynamic>);
          return table.columns;
        }
        throw Exception('Failed to load columns: ${response.statusCode}');
      }

      final data = jsonDecode(response.body);
      // Columns might be in 'list' or directly as a list
      final columnsRaw = data['list'] ?? data;
      if (columnsRaw is List) {
        return columnsRaw
            .map((c) => NocoDBColumn.fromJson(c as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  // ─── Record Operations ────────────────────────────────────

  /// Get records from a table with pagination.
  Future<NocoDBRecordList> getRecords(
    String tableId, {
    int limit = 25,
    int offset = 0,
    String? search,
    String? fields,
    String? sort,
  }) async {
    _setLoading(true);
    try {
      final queryParams = <String, String>{
        'limit': limit.toString(),
        'offset': offset.toString(),
      };

      if (search != null && search.isNotEmpty) {
        queryParams['where'] = search;
      }
      if (fields != null && fields.isNotEmpty) {
        queryParams['fields'] = fields;
      }
      if (sort != null && sort.isNotEmpty) {
        queryParams['sort'] = sort;
      }

      final response = await http.get(
        _uri('/api/v2/tables/$tableId/records', queryParams.isEmpty ? null : queryParams),
        headers: _headers,
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to load records: ${response.statusCode}');
      }

      final data = jsonDecode(response.body);
      final recordList = NocoDBRecordList.fromJson(data);

      _setLoading(false);
      return recordList;
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  /// Create a new record.
  Future<NocoDBRecord> createRecord(String tableId, Map<String, dynamic> data) async {
    try {
      final response = await http.post(
        _uri('/api/v2/tables/$tableId/records'),
        headers: _headers,
        body: jsonEncode(data),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        final errorBody = jsonDecode(response.body);
        throw Exception(errorBody['message'] ?? 'Failed to create record: ${response.statusCode}');
      }

      return NocoDBRecord.fromJson(jsonDecode(response.body));
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  /// Update an existing record.
  Future<NocoDBRecord> updateRecord(String tableId, String recordId, Map<String, dynamic> data) async {
    try {
      final payload = {'Id': recordId, ...data};

      final response = await http.patch(
        _uri('/api/v2/tables/$tableId/records'),
        headers: _headers,
        body: jsonEncode(payload),
      );

      if (response.statusCode != 200) {
        final errorBody = jsonDecode(response.body);
        throw Exception(errorBody['message'] ?? 'Failed to update record: ${response.statusCode}');
      }

      return NocoDBRecord.fromJson(jsonDecode(response.body));
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  /// Delete a record by ID.
  Future<void> deleteRecord(String tableId, String recordId) async {
    try {
      final response = await http.delete(
        _uri('/api/v2/tables/$tableId/records', {'Id': recordId}),
        headers: _headers,
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to delete record: ${response.statusCode}');
      }
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  /// Delete multiple records by IDs.
  Future<void> deleteRecords(String tableId, List<String> recordIds) async {
    try {
      final response = await http.delete(
        _uri('/api/v2/tables/$tableId/records'),
        headers: _headers,
        body: jsonEncode({'Id': recordIds}),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to delete records: ${response.statusCode}');
      }
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  /// Test the connection by trying to fetch bases.
  Future<bool> testConnection() async {
    try {
      final response = await http.get(
        _uri('/api/v2/meta/bases'),
        headers: _headers,
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}