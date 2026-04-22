import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/nocodb_models.dart';
import '../services/nocodb_api_service.dart';
import '../services/config_service.dart';
import '../screens/record_list_screen.dart';

class TableListScreen extends StatefulWidget {
  const TableListScreen({super.key});

  @override
  State<TableListScreen> createState() => _TableListScreenState();
}

class _TableListScreenState extends State<TableListScreen> {
  List<NocoDBTable> _tables = [];
  List<NocoDBBaseInfo> _bases = [];
  NocoDBBaseInfo? _selectedBase;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final api = context.read<NocoDBApiService>();
      final config = context.read<ConfigService>();

      // Try to get bases first
      try {
        _bases = await api.getBases();
        if (_bases.isNotEmpty) {
          // Use configured baseId or default to first base
          if (config.baseId != null) {
            _selectedBase = _bases.where((b) => b.id == config.baseId).firstOrNull ?? _bases.first;
          } else {
            _selectedBase = _bases.first;
          }
        }
      } catch (_) {
        // If we can't list bases, try with configured baseId
        if (config.baseId != null) {
          _selectedBase = NocoDBBaseInfo(id: config.baseId!, title: 'Project');
          _bases = [_selectedBase!];
        }
      }

      if (_selectedBase != null) {
        _tables = await api.getTables(_selectedBase!.id);
      }

      setState(() => _isLoading = false);
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _navigateToTable(NocoDBTable table) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => RecordListScreen(table: table),
      ),
    );
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Disconnect?'),
        content: const Text('This will remove your NocoDB connection settings.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Disconnect')),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<ConfigService>().clear();
      context.read<NocoDBApiService>().clearConfig();
      Navigator.of(context).pushReplacementNamed('/config');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('NocoDB'),
        centerTitle: false,
        actions: [
          if (_bases.length > 1)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<NocoDBBaseInfo>(
                  value: _selectedBase,
                  icon: const Icon(Icons.arrow_drop_down, size: 20),
                  underline: const SizedBox(),
                  style: Theme.of(context).textTheme.bodyMedium,
                  items: _bases.map((base) => DropdownMenuItem(
                    value: base,
                    child: Text(base.title, overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (base) async {
                    if (base != null && base != _selectedBase) {
                      setState(() => _selectedBase = base);
                      final api = context.read<NocoDBApiService>();
                      try {
                        final tables = await api.getTables(base.id);
                        setState(() => _tables = tables);
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error loading tables: $e')),
                        );
                      }
                    }
                  },
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.settings_rounded),
            tooltip: 'Settings',
            onPressed: () async {
              await Navigator.of(context).pushNamed('/config');
              _loadData(); // Reload after potential config changes
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Disconnect',
            onPressed: _logout,
          ),
        ],
      ),
      body: _buildBody(colorScheme),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadData,
        tooltip: 'Refresh tables',
        child: const Icon(Icons.refresh_rounded),
      ),
    );
  }

  Widget _buildBody(ColorScheme colorScheme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 48, color: colorScheme.error),
              const SizedBox(height: 16),
              Text('Failed to load tables', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: colorScheme.error)),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _loadData,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_tables.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.table_chart_outlined, size: 64, color: colorScheme.outline),
              const SizedBox(height: 16),
              Text('No tables found', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                'Create some tables in your NocoDB project or check your Base ID.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _loadData,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Refresh'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _tables.length,
        itemBuilder: (context, index) {
          final table = _tables[index];
          return _TableCard(
            table: table,
            onTap: () => _navigateToTable(table),
          );
        },
      ),
    );
  }
}

class _TableCard extends StatelessWidget {
  final NocoDBTable table;
  final VoidCallback onTap;

  const _TableCard({required this.table, required this.onTap});

  IconData _getTableIcon(String tableTitle) {
    final lower = tableTitle.toLowerCase();
    if (lower.contains('user') || lower.contains('people') || lower.contains('member')) {
      return Icons.people_rounded;
    } else if (lower.contains('product') || lower.contains('item')) {
      return Icons.inventory_2_rounded;
    } else if (lower.contains('order') || lower.contains('purchase')) {
      return Icons.shopping_cart_rounded;
    } else if (lower.contains('task') || lower.contains('todo') || lower.contains('project')) {
      return Icons.task_rounded;
    } else if (lower.contains('comment') || lower.contains('review') || lower.contains('feedback')) {
      return Icons.comment_rounded;
    } else if (lower.contains('category') || lower.contains('tag')) {
      return Icons.label_rounded;
    } else if (lower.contains('file') || lower.contains('document') || lower.contains('attachment')) {
      return Icons.folder_rounded;
    }
    return Icons.table_chart_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant.withAlpha(80)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _getTableIcon(table.title),
                  color: colorScheme.onPrimaryContainer,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      table.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (table.description != null && table.description!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        table.description!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      '${table.columns.length} columns',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colorScheme.outline,
                          ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colorScheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}