import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/config_service.dart';
import '../services/nocodb_api_service.dart';

class ConfigScreen extends StatefulWidget {
  const ConfigScreen({super.key});

  @override
  State<ConfigScreen> createState() => _ConfigScreenState();
}

class _ConfigScreenState extends State<ConfigScreen> {
  final _formKey = GlobalKey<FormState>();
  final _baseUrlController = TextEditingController();
  final _apiTokenController = TextEditingController();
  final _baseIdController = TextEditingController();
  bool _isTesting = false;
  bool _obscureToken = true;

  @override
  void initState() {
    super.initState();
    final config = context.read<ConfigService>();
    _baseUrlController.text = config.baseUrl ?? '';
    _apiTokenController.text = config.apiToken ?? '';
    _baseIdController.text = config.baseId ?? '';
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _apiTokenController.dispose();
    _baseIdController.dispose();
    super.dispose();
  }

  Future<void> _testAndSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isTesting = true);

    final baseUrl = _baseUrlController.text.trim().replaceAll(RegExp(r'/+$'), '');
    final apiToken = _apiTokenController.text.trim();
    final baseId = _baseIdController.text.trim().isEmpty ? null : _baseIdController.text.trim();

    // Test the connection
    final apiService = NocoDBApiService();
    apiService.configure(baseUrl: baseUrl, apiToken: apiToken, baseId: baseId);

    final success = await apiService.testConnection();

    if (!mounted) return;

    if (success) {
      // Save config
      final config = context.read<ConfigService>();
      await config.save(baseUrl: baseUrl, apiToken: apiToken, baseId: baseId);

      // Configure the global API service
      context.read<NocoDBApiService>().configure(
            baseUrl: baseUrl,
            apiToken: apiToken,
            baseId: baseId,
          );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Connected to NocoDB successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pushReplacementNamed('/tables');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Connection failed. Check your URL and token.'),
          backgroundColor: Colors.red,
        ),
      );
    }

    setState(() => _isTesting = false);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Icon(
                      Icons.storage_rounded,
                      size: 64,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Connect to NocoDB',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Enter your NocoDB server URL and API token to get started.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),

                    // Base URL field
                    TextFormField(
                      controller: _baseUrlController,
                      decoration: InputDecoration(
                        labelText: 'NocoDB URL',
                        hintText: 'https://your-nocodb.instance.com',
                        prefixIcon: const Icon(Icons.link_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      keyboardType: TextInputType.url,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter your NocoDB URL';
                        }
                        final uri = Uri.tryParse(value.trim());
                        if (uri == null || !uri.hasScheme) {
                          return 'Please enter a valid URL (include https://)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // API Token field
                    TextFormField(
                      controller: _apiTokenController,
                      decoration: InputDecoration(
                        labelText: 'API Token',
                        hintText: 'Your xc-token',
                        prefixIcon: const Icon(Icons.key_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(_obscureToken ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => _obscureToken = !_obscureToken),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      obscureText: _obscureToken,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter your API token';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Base ID field (optional)
                    TextFormField(
                      controller: _baseIdController,
                      decoration: InputDecoration(
                        labelText: 'Base/Project ID (Optional)',
                        hintText: 'Leave empty to auto-detect',
                        prefixIcon: const Icon(Icons.folder_open_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Connect button
                    FilledButton.icon(
                      onPressed: _isTesting ? null : _testAndSave,
                      icon: _isTesting
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colorScheme.onPrimary,
                              ),
                            )
                          : const Icon(Icons.login_rounded),
                      label: Text(_isTesting ? 'Testing connection...' : 'Connect'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Help text
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.info_outline, size: 18, color: colorScheme.primary),
                              const SizedBox(width: 8),
                              Text(
                                'How to find your credentials',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '1. Open your NocoDB dashboard\n'
                            '2. Go to Project Settings → API Tokens\n'
                            '3. Create or copy an API token\n'
                            '4. The Base URL is the address you see in your browser\n'
                            '5. The Base/Project ID is visible in the URL path',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}