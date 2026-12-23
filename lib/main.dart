import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'controllers/catalogo_controller.dart';
import 'controllers/corte_form_controller.dart';
import 'controllers/dashboard_controller.dart';
import 'controllers/historial_controller.dart';
import 'controllers/theme_controller.dart';
import 'services/backup_service.dart';
import 'services/database_service.dart';
import 'services/theme_prefs_service.dart';
import 'theme/app_theme.dart';
import 'views/navigation_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_MX');

  final dbService = DatabaseService();
  final themeController = ThemeController(ThemePrefsService());
  await themeController.cargar();

  runApp(
    MultiProvider(
      providers: [
        Provider<BackupService>(create: (_) => BackupService(dbService)),
        ChangeNotifierProvider.value(value: themeController),
        ChangeNotifierProvider(create: (_) => CatalogoController(dbService)),
        ChangeNotifierProvider(create: (_) => DashboardController(dbService)),
        ChangeNotifierProvider(create: (_) => CorteFormController(dbService)),
        ChangeNotifierProvider(create: (_) => HistorialController(dbService)),
      ],
      child: const CortesLucyApp(),
    ),
  );
}

class CortesLucyApp extends StatelessWidget {
  const CortesLucyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeCtrl = context.watch<ThemeController>();

    return MaterialApp(
      title: 'Cortes de Caja',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeCtrl.mode,
      locale: const Locale('es', 'MX'),
      supportedLocales: const [
        Locale('es', 'MX'),
        Locale('es'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const NavigationShell(),
    );
  }
}
