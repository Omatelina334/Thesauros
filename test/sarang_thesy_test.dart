import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:thesauros/main.dart';
import 'package:thesauros/models/transaction_item.dart';
import 'package:thesauros/providers/finance_provider.dart';
import 'package:thesauros/services/database_service.dart';
import 'package:thesauros/widgets/blinking_peek_mascot.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  Future<FinanceProvider> createTestProvider({
    DateTime? fixedNow,
  }) async {
    final dbService = DatabaseService();
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        singleInstance: false,
        version: 7,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE wallets (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              type TEXT NOT NULL,
              balance INTEGER NOT NULL DEFAULT 0,
              color_value INTEGER NOT NULL,
              icon_code_point INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE allocation_buckets (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              percentage REAL NOT NULL DEFAULT 0,
              color_value INTEGER NOT NULL,
              icon_code_point INTEGER NOT NULL,
              sort_order INTEGER NOT NULL DEFAULT 0,
              archived INTEGER NOT NULL DEFAULT 0,
              is_saving INTEGER NOT NULL DEFAULT 0,
              is_system INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE transactions (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              type TEXT NOT NULL,
              amount INTEGER NOT NULL,
              wallet_id INTEGER NOT NULL,
              to_wallet_id INTEGER,
              bucket_id INTEGER,
              title TEXT NOT NULL,
              note TEXT NOT NULL DEFAULT '',
              date TEXT NOT NULL,
              is_opening INTEGER NOT NULL DEFAULT 0,
              source TEXT NOT NULL DEFAULT 'manual',
              group_id TEXT,
              FOREIGN KEY (wallet_id) REFERENCES wallets (id),
              FOREIGN KEY (to_wallet_id) REFERENCES wallets (id),
              FOREIGN KEY (bucket_id) REFERENCES allocation_buckets (id)
            )
          ''');
          await db.execute('''
            CREATE TABLE capital_configs (
              month_key TEXT PRIMARY KEY,
              manual_capital INTEGER NOT NULL DEFAULT 0,
              use_actual_income INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE period_allocations (
              period_key TEXT NOT NULL,
              bucket_id INTEGER NOT NULL,
              percentage REAL NOT NULL,
              PRIMARY KEY (period_key, bucket_id),
              FOREIGN KEY (bucket_id) REFERENCES allocation_buckets (id)
            )
          ''');
          await db.execute('''
            CREATE TABLE auto_capture_log (
              notif_key TEXT PRIMARY KEY,
              created_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE app_settings (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
          await db.insert('app_settings', {'key': 'onboarding_done', 'value': '1'});
          await db.insert('app_settings', {'key': 'guide_version', 'value': '1'});
          await db.insert('app_settings', {'key': 'language_mode', 'value': 'id'});
          await db.insert('wallets', {
            'name': 'Peti Utama',
            'type': 'cash',
            'balance': 0,
            'color_value': 0xFF1C1D1A,
            'icon_code_point': 0xe55d,
          });
          await db.insert('allocation_buckets', {
            'name': 'Makan & Minum',
            'percentage': 40,
            'color_value': 0xFF7B9449,
            'icon_code_point': 0xe532,
            'sort_order': 0,
            'archived': 0,
            'is_saving': 0,
            'is_system': 0,
          });
          await db.insert('allocation_buckets', {
            'name': 'Tabungan',
            'percentage': 60,
            'color_value': 0xFF3E635B,
            'icon_code_point': 0xe55d,
            'sort_order': 1,
            'archived': 0,
            'is_saving': 1,
            'is_system': 0,
          });
          await db.insert('allocation_buckets', {
            'name': 'Biaya Admin',
            'percentage': 0,
            'color_value': 0xFFD97706,
            'icon_code_point': 0xe623,
            'sort_order': 999,
            'archived': 0,
            'is_saving': 0,
            'is_system': 1,
          });
        },
      ),
    );
    await dbService.initForTest(db);
    addTearDown(db.close);
    final provider = FinanceProvider(
      databaseService: dbService,
      nowProvider: fixedNow != null ? () => fixedNow : null,
    );
    await provider.initialize();
    return provider;
  }

  group('Prompt 05 · Sarang Thesy Warm Brutal Drawer', () {
    testWidgets(
        'Opens via long-press on Thesy, displays 6 grid items, live-masks Beranda amounts, and replays Guide cleanly',
        (tester) async {
      final now = DateTime(2026, 11, 20, 9, 0);
      final provider = await tester.runAsync(() => createTestProvider(fixedNow: now));
      await tester.runAsync(() async {
        await provider!.addTransaction(
          TransactionItem(
            type: TransactionType.income,
            amount: 3200000,
            walletId: provider.primaryWalletId,
            title: 'Gaji',
            date: now,
          ),
        );
      });

      await tester.pumpWidget(ThesaurosApp(provider: provider));
      await tester.pumpAndSettle();

      expect(find.text('Rp 3.200.000'), findsWidgets);

      // 1. Open via long-press on Thesy
      await tester.longPress(find.byType(BlinkingPeekMascot));
      await tester.pumpAndSettle();

      // Default greeting without nickname + 100% OFFLINE sticker
      expect(find.text('Halo, penjaga peti'), findsOneWidget);
      expect(find.text('100% OFFLINE'), findsOneWidget);

      // Verify all 6 menu items in the 2-col grid
      expect(find.text('Pengaturan'), findsOneWidget);
      expect(find.text('Backup & Export'), findsOneWidget);
      expect(find.text('Pindah Dana'), findsOneWidget);
      expect(find.text('Panduan'), findsOneWidget);
      expect(find.text('Tentang & Privasi'), findsOneWidget);
      final grid = tester.widget<GridView>(find.byType(GridView));
      expect(grid.childrenDelegate.estimatedChildCount, 6);

      // 2. Toggle Sembunyikan Rp inside Sarang -> updates Beranda immediately!
      await tester.tap(find.text('Sembunyikan Rp'));
      await tester.pumpAndSettle();
      expect(provider!.hideAmounts, isTrue);
      expect(find.text('Rp 3.200.000'), findsNothing);

      // 3. Tap Panduan -> closes panel, moves to Beranda, starts tour!
      await tester.ensureVisible(find.text('Panduan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Panduan'));
      await tester.pumpAndSettle();
      expect(find.text('Halo, penjaga peti'), findsNothing);
      expect(find.textContaining('Ini petimu.'), findsOneWidget);

      // Finish guide cleanly
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      // 4. Open via Semantics custom action "Buka Sarang Thesy"
      final handle = tester.ensureSemantics();
      await tester.pumpAndSettle();
      final thesySemantics = tester.getSemantics(
        find.bySemanticsLabel(RegExp('Thesy maskot')),
      );
      final data = thesySemantics.getSemanticsData();
      expect(data.customSemanticsActionIds, isNotNull);
      expect(data.customSemanticsActionIds, isNotEmpty);
      final actionId = data.customSemanticsActionIds!.first;
      thesySemantics.owner!.performAction(
        thesySemantics.id,
        SemanticsAction.customAction,
        actionId,
      );
      await tester.pumpAndSettle();
      expect(find.text('Halo, penjaga peti'), findsOneWidget);
      handle.dispose();

      // Let async SQLite setting writes settle cleanly before in-memory DB teardown
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
    });
  });
}
