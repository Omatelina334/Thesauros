import 'dart:io' show Platform;

import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'providers/finance_provider.dart';
import 'screens/home_shell.dart';
import 'theme/app_theme.dart';

void _registerBundledFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    try {
      final bricolage =
          await rootBundle.loadString('assets/fonts/OFL_BricolageGrotesque.txt');
      yield LicenseEntryWithLineBreaks(
        const ['Bricolage Grotesque'],
        bricolage,
      );
    } catch (_) {}
    try {
      final jakarta =
          await rootBundle.loadString('assets/fonts/OFL_PlusJakartaSans.txt');
      yield LicenseEntryWithLineBreaks(
        const ['Plus Jakarta Sans'],
        jakarta,
      );
    } catch (_) {}
  });
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  _registerBundledFontLicenses();
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  runApp(const ThesaurosApp());
}

class ThesaurosApp extends StatelessWidget {
  final FinanceProvider? provider;

  const ThesaurosApp({super.key, this.provider});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<FinanceProvider>(
      create: (_) {
        final p = provider ?? FinanceProvider();
        if (provider == null) {
          p.initialize();
        }
        return p;
      },
      child: Consumer<FinanceProvider>(
        builder: (_, p, _) => MaterialApp(
          title: 'Thesauros',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: p.themeMode,
          home: const HomeShell(),
        ),
      ),
    );
  }
}
