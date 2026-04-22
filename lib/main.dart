import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/config_service.dart';
import 'services/nocodb_api_service.dart';
import 'screens/config_screen.dart';
import 'screens/table_list_screen.dart';
import 'screens/record_list_screen.dart';
import 'screens/record_form_screen.dart';

void main() {
  runApp(const NocoDBApp());
}

class NocoDBApp extends StatelessWidget {
  const NocoDBApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ConfigService()..load()),
        ChangeNotifierProvider(create: (_) => NocoDBApiService()),
      ],
      child: Consumer<ConfigService>(
        builder: (context, config, _) {
          // Update API service when config changes
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (config.isConfigured) {
              context.read<NocoDBApiService>().configure(
                    baseUrl: config.baseUrl!,
                    apiToken: config.apiToken!,
                  );
            }
          });

          return MaterialApp(
            title: 'NocoDB',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorSchemeSeed: const Color(0xFF6750A4),
              useMaterial3: true,
              brightness: Brightness.light,
            ),
            darkTheme: ThemeData(
              colorSchemeSeed: const Color(0xFF6750A4),
              useMaterial3: true,
              brightness: Brightness.dark,
            ),
            themeMode: ThemeMode.system,
            home: config.isConfigured
                ? const TableListScreen()
                : const ConfigScreen(),
            routes: {
              '/config': (context) => const ConfigScreen(),
              '/tables': (context) => const TableListScreen(),
              '/records': (context) => const RecordListScreen(),
              '/record_form': (context) => const RecordFormScreen(),
            },
          );
        },
      ),
    );
  }
}