import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:thesauros/content/thesy_lines.dart';
import 'package:thesauros/main.dart';
import 'package:thesauros/models/allocation_bucket.dart';
import 'package:thesauros/models/transaction_item.dart';
import 'package:thesauros/providers/finance_provider.dart';
import 'package:thesauros/services/database_service.dart';
import 'package:thesauros/utils/formatters.dart';
import 'package:thesauros/widgets/blinking_peek_mascot.dart';
import 'package:thesauros/widgets/thesy_tap_controller.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  Future<FinanceProvider> createTestProvider({
    bool onboarded = true,
    bool guideCompleted = true,
    DateTime? fixedNow,
    String? languageMode = 'id',
    Locale Function()? localeProvider,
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
          if (onboarded) {
            await db.insert('app_settings', {
              'key': 'onboarding_done',
              'value': '1',
            });
          }
          if (guideCompleted) {
            await db.insert('app_settings', {
              'key': 'guide_version',
              'value': '1',
            });
          }
          if (languageMode != null) {
            await db.insert('app_settings', {
              'key': 'language_mode',
              'value': languageMode,
            });
          }
          await db.insert('wallets', {
            'name': 'Peti Utama',
            'type': 'cash',
            'balance': 0,
            'color_value': 0xFF1C1D1A,
            'icon_code_point': 0xe55d,
          });
          await db.insert('allocation_buckets', {
            'name': 'Makan & Minum',
            'percentage': 30,
            'color_value': 0xFF7B9449,
            'icon_code_point': 0xe532,
            'sort_order': 0,
            'archived': 0,
            'is_saving': 0,
          });
          await db.insert('allocation_buckets', {
            'name': 'Kebutuhan Sehari-hari',
            'percentage': 50,
            'color_value': 0xFF1C1D1A,
            'icon_code_point': 0xe59c,
            'sort_order': 1,
            'archived': 0,
            'is_saving': 0,
          });
          await db.insert('allocation_buckets', {
            'name': 'Tabungan',
            'percentage': 20,
            'color_value': 0xFF3E635B,
            'icon_code_point': 0xe55d,
            'sort_order': 2,
            'archived': 0,
            'is_saving': 1,
          });
        },
      ),
    );
    await dbService.initForTest(db);
    addTearDown(db.close);
    final provider = FinanceProvider(
      databaseService: dbService,
      nowProvider: fixedNow != null ? () => fixedNow : null,
      localeProvider: localeProvider,
    );
    await provider.initialize();
    return provider;
  }

  test('Unified balance, isSaving protection, HeroMood thresholds & events work',
      () async {
    final now = DateTime(2026, 11, 21); // 10 days left in Nov (21..30)
    final provider = await createTestProvider(fixedNow: now);
    final chestId = provider.primaryWalletId;
    final foodBucketId = provider.buckets.first.id!;

    final events = <FinanceEvent>[];
    final sub = provider.events.listen(events.add);
    addTearDown(sub.cancel);

    expect(provider.heroMood, HeroMood.empty);

    // Expense without income -> negative balance mood & safeDailySpend = 0
    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.expense,
        amount: 200000,
        walletId: chestId,
        bucketId: foodBucketId,
        title: 'Kopi & Snack',
        date: now,
      ),
    );
    expect(provider.totalBalance, -200000);
    expect(provider.heroMood, HeroMood.negativeBalance);
    expect(provider.safeDailySpend, 0);

    // Add income of Rp 10.000.000 -> balance 9.800.000, capital 10.000.000
    // Saving bucket (20% = 2.000.000) is EXCLUDED from spendable capital (8.000.000)!
    // Spendable remaining = 8.000.000 - 200.000 = 7.800.000 / 10 days = 780.000
    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.income,
        amount: 10000000,
        walletId: chestId,
        title: 'Gaji Bulanan',
        date: now,
      ),
    );
    expect(provider.totalBalance, 9800000);
    expect(provider.effectiveCapital, 10000000);
    expect(provider.savingAllocatedAmount, 2000000);
    expect(provider.spendableCapital, 8000000);
    expect(provider.safeDailySpend, 780000);
    expect(provider.heroMood, HeroMood.safe);
    expect(events.last, isA<IncomeAddedEvent>());

    // Push Makan & Minum (budget 3.000.000) to 85% (2.550.000 total) -> crossed80 event!
    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.expense,
        amount: 2350000,
        walletId: chestId,
        bucketId: foodBucketId,
        title: 'Belanja Dapur',
        date: now,
      ),
    );
    expect(provider.heroMood, HeroMood.runningLow);
    expect(events.last, isA<ExpenseAddedEvent>());
    expect((events.last as ExpenseAddedEvent).crossed80, true);

    // Push Makan & Minum past 100% -> crossed100 event!
    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.expense,
        amount: 600000,
        walletId: chestId,
        bucketId: foodBucketId,
        title: 'Makan Keluarga',
        date: now,
      ),
    );
    expect(provider.heroMood, HeroMood.overBudget);
    expect((events.last as ExpenseAddedEvent).crossed100, true);
  });

  test('Onboarding Saldo Awal fills balance without inflating income & honors next period',
      () async {
    final nov28 = DateTime(2026, 11, 28);
    final provider = await createTestProvider(
      onboarded: false,
      fixedNow: nov28,
    );

    await provider.completeOnboarding(
      initialManualCapital: 1900000,
      presetKey: '50_30_20',
      applyToNextPeriod: true,
    );

    expect(provider.onboardingDone, true);
    expect(provider.selectedPeriodKey, '2026-12');
    expect(provider.totalBalance, 1900000);
    expect(provider.monthlyIncome, 0); // is_opening excluded from income stats!
    expect(provider.effectiveCapital, 1900000);
    expect(provider.unrecordedCapitalGap, 0);
    // 50/30/20 marks 20% Tabungan & Investasi as isSaving -> 80% = 1.520.000 spendable over 31 Dec days
    expect(provider.savingAllocatedAmount, 380000);
    expect(provider.spendableCapital, 1520000);
    expect(provider.remainingDaysInPeriod, 31);
    expect(provider.safeDailySpend.round(), (1520000 / 31).round());
  });

  test('Unrecorded manual capital shows gap, caps safeDailySpend to 0 & resolves on 1-tap record',
      () async {
    final now = DateTime(2026, 11, 15);
    final provider = await createTestProvider(fixedNow: now);

    await provider.updateCapitalConfig(
      manualCapital: 2000000,
      useActualIncome: false,
    );
    expect(provider.totalBalance, 0);
    expect(provider.safeDailySpend, 0); // Never recommend spending when balance is 0
    expect(provider.unrecordedCapitalGap, 2000000);

    await provider.recordOpeningBalance(provider.unrecordedCapitalGap);
    expect(provider.totalBalance, 2000000);
    expect(provider.unrecordedCapitalGap, 0);
    expect(provider.safeDailySpend, greaterThan(0));
  });

  test('Applying preset & archiving bucket preserve transaction categories',
      () async {
    final now = DateTime(2026, 11, 15);
    final provider = await createTestProvider(fixedNow: now);
    final foodBucket = provider.buckets.first;

    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.expense,
        amount: 75000,
        walletId: provider.primaryWalletId,
        bucketId: foodBucket.id,
        title: 'Nasi Padang',
        date: now,
      ),
    );

    await provider.applyPreset('50_30_20');
    expect(provider.buckets.length, 3);
    expect(provider.totalAllocatedPercentage, 100);
    expect(provider.buckets.last.isSaving, true);

    final tx = provider.transactions.first;
    expect(tx.bucketId, foodBucket.id);
    expect(provider.bucketById(tx.bucketId)?.name, 'Makan & Minum');
    expect(provider.spendingBreakdown.first.name, 'Makan & Minum');

    final pokokBucket = provider.buckets.first;
    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.expense,
        amount: 120000,
        walletId: provider.primaryWalletId,
        bucketId: pokokBucket.id,
        title: 'Listrik',
        date: now,
      ),
    );
    await provider.removeBucket(pokokBucket.id!);

    final listrikTx =
        provider.transactions.firstWhere((t) => t.title == 'Listrik');
    expect(listrikTx.bucketId, pokokBucket.id);
    expect(provider.bucketById(listrikTx.bucketId)?.name, 'Kebutuhan Pokok');
  });

  test('Payday period (tgl 25), rollover inheritance & per-period isolation',
      () async {
    final now = DateTime(2026, 11, 28);
    final provider = await createTestProvider(fixedNow: now);

    await provider.setPeriodStartDay(25);
    expect(provider.selectedPeriodKey, '2026-11');
    expect(provider.selectedPeriodLabel, '25 Nov – 24 Des');

    await provider.updateCapitalConfig(
      manualCapital: 6000000,
      useActualIncome: false,
    );

    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.expense,
        amount: 100000,
        walletId: provider.primaryWalletId,
        bucketId: provider.buckets.first.id,
        title: 'Gajian Dinner',
        date: DateTime(2026, 11, 25),
      ),
    );
    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.expense,
        amount: 50000,
        walletId: provider.primaryWalletId,
        bucketId: provider.buckets.first.id,
        title: 'Makan Sebelum Gajian',
        date: DateTime(2026, 11, 24),
      ),
    );

    expect(provider.monthlyTransactions.length, 1);
    expect(provider.monthlyTransactions.first.title, 'Gajian Dinner');

    await provider.changeMonth(1);
    expect(provider.selectedPeriodKey, '2026-12');
    expect(provider.effectiveCapital, 6000000);

    final foodDec = provider.buckets.first;
    await provider.editBucket(foodDec.copyWith(percentage: 20));
    expect(provider.buckets.first.percentage, 20);

    await provider.changeMonth(-1);
    expect(provider.selectedPeriodKey, '2026-11');
    expect(provider.buckets.first.percentage, 30);

    await provider.changeMonth(-1);
    expect(
      AppFormatters.isDateInPeriod(
        provider.defaultDateForSelectedPeriod,
        provider.selectedMonth,
        provider.periodStartDay,
      ),
      true,
    );
  });

  test('Optimistic remove + Undo & Quick Repeat keep balance exact', () async {
    final now = DateTime(2026, 11, 10);
    final provider = await createTestProvider(fixedNow: now);

    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.income,
        amount: 1000000,
        walletId: provider.primaryWalletId,
        title: 'Bonus',
        date: now,
      ),
    );
    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.expense,
        amount: 150000,
        walletId: provider.primaryWalletId,
        bucketId: null,
        title: 'Ongkir',
        date: now,
      ),
    );

    expect(provider.totalBalance, 850000);
    expect(provider.spendingBreakdown.first.name, 'Tanpa Pos');

    final expenseItem =
        provider.transactions.firstWhere((t) => t.title == 'Ongkir');
    await provider.removeTransaction(expenseItem);
    expect(provider.totalBalance, 1000000);

    await provider.restoreTransaction(expenseItem);
    expect(provider.totalBalance, 850000);

    // Quick Repeat duplicates transaction today
    await provider.repeatTransactionToday(expenseItem);
    expect(provider.totalBalance, 700000);
    expect(provider.transactions.length, 3);
  });

  test('Indonesian compactRupiah comma & ThousandsSeparatorFormatter work', () {
    expect(AppFormatters.compactRupiah(1900000), 'Rp 1,9 jt');
    expect(AppFormatters.compactRupiah(2000000), 'Rp 2 jt');

    final formatter = ThousandsSeparatorFormatter();
    final res = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(
        text: '1500000',
        selection: TextSelection.collapsed(offset: 7),
      ),
    );
    expect(res.text, '1.500.000');
    expect(res.selection.baseOffset, 9);
  });

  test('Previous period recap calculates Nov savings on Dec 1 & persists dismiss',
      () async {
    final dec1 = DateTime(2026, 12, 1, 9, 0);
    final provider = await createTestProvider(fixedNow: dec1);

    expect(provider.visiblePreviousPeriodRecap, isNull);

    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.income,
        amount: 5000000,
        walletId: provider.primaryWalletId,
        title: 'Gaji Nov',
        date: DateTime(2026, 11, 2),
      ),
    );
    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.expense,
        amount: 3400000,
        walletId: provider.primaryWalletId,
        bucketId: provider.buckets.first.id,
        title: 'Pengeluaran Nov',
        date: DateTime(2026, 11, 18),
      ),
    );

    final recap = provider.visiblePreviousPeriodRecap;
    expect(recap, isNotNull);
    expect(recap!.periodKey, '2026-11');
    expect(recap.savedAmount, 1600000);
    expect(recap.savingsRate.round(), 32);

    await provider.jumpToPeriodKey('2026-11');
    expect(provider.selectedPeriodKey, '2026-11');
    expect(provider.visiblePreviousPeriodRecap, isNull);

    await provider.jumpToPeriodKey('2026-12');
    expect(provider.visiblePreviousPeriodRecap, isNotNull);

    await provider.dismissPreviousPeriodRecap();
    expect(provider.visiblePreviousPeriodRecap, isNull);

    await provider.setRecapNotifEnabled(false);
    expect(provider.recapNotifEnabled, false);
  });

  test('Uncategorized queue, 1-tap bucket assignment & period activity keys work',
      () async {
    final now = DateTime(2026, 11, 28);
    final provider = await createTestProvider(fixedNow: now);
    final foodId = provider.buckets.first.id!;

    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.expense,
        amount: 20000,
        walletId: provider.primaryWalletId,
        bucketId: null,
        title: 'Kopi Kenangan',
        source: 'auto:GoPay',
        date: now,
      ),
    );
    // Manual entry 3 minutes earlier with identical amount -> duplicate hint!
    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.expense,
        amount: 20000,
        walletId: provider.primaryWalletId,
        bucketId: foodId,
        title: 'Kopi Manual',
        date: now.subtract(const Duration(minutes: 3)),
      ),
    );

    expect(provider.periodKeysWithTransactions.contains('2026-11'), true);
    expect(provider.uncategorizedPeriodExpenses.length, 1);
    final uncat = provider.uncategorizedPeriodExpenses.first;
    expect(uncat.autoSourceName, 'GoPay');
    expect(provider.findPossibleDuplicate(uncat)?.title, 'Kopi Manual');

    // 1-tap assign to Makan & Minum
    await provider.assignBucketToTransaction(uncat, foodId);
    expect(provider.uncategorizedPeriodExpenses, isEmpty);
    expect(provider.spentForBucket(foodId), 40000);

    // Auto-capture setting persists
    await provider.setAutoCaptureEnabled(true);
    expect(provider.autoCaptureEnabled, true);
  });

  testWidgets('Thesauros Lean MVP renders Beranda, Alokasi, Month Picker & Riwayat Calendar', (
    tester,
  ) async {
    final provider = await tester.runAsync(() => createTestProvider());
    await tester.pumpWidget(ThesaurosApp(provider: provider));
    await tester.pumpAndSettle();

    expect(find.text('Thesauros'), findsOneWidget);
    expect(find.text('Saldo Saat Ini'), findsOneWidget);
    expect(find.text('Catat Pemasukan Pertama'), findsOneWidget);

    // Tap MonthPill label to open Month/Year quick picker
    await tester.tap(find.text(provider!.selectedPeriodLabel).first);
    await tester.pumpAndSettle();
    expect(find.text('Periode Ini'), findsOneWidget);
    expect(find.text('Des'), findsOneWidget);
    await tester.tap(find.text('Periode Ini'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Alokasi'));
    await tester.pumpAndSettle();
    expect(find.text('Alokasi Modal'), findsOneWidget);
    expect(find.text('Modal Periode Ini'), findsOneWidget);
    expect(find.text('Makan & Minum'), findsOneWidget);
    expect(find.text('Tabungan 20%'), findsOneWidget);

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat'), findsWidgets);

    // Toggle Daily Calendar view in Riwayat
    await tester.tap(find.byIcon(Icons.calendar_month_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Sen'), findsOneWidget);
    expect(find.text('Min'), findsOneWidget);
  });

  test('ThesyTapController steady taps always advance advice & rapid <450ms spam escalates to annoyed/angry',
      () async {
    final now = DateTime(2026, 11, 29, 20, 0); // After 19:00, 2 days left in Nov
    final provider = await createTestProvider(fixedNow: now);
    final foodId = provider.buckets.first.id!;

    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.income,
        amount: 1000000,
        walletId: provider.primaryWalletId,
        title: 'Gaji',
        date: DateTime(2026, 11, 1),
      ),
    );
    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.expense,
        amount: 255000, // 85% of 300.000
        walletId: provider.primaryWalletId,
        bucketId: foodId,
        title: 'Makan',
        date: DateTime(2026, 11, 10),
      ),
    );

    // Guard: every static Thesy line (ID & EN) stays concise (<= 52 chars) so bubbles never clip
    for (final line in [
      ThesyLines.skippedGuideHint,
      ThesyLines.skippedGuideHintEn,
      ThesyLines.nestDiscoveryHint,
      ThesyLines.nestDiscoveryHintEn,
      ...ThesyLines.generalAdvice,
      ...ThesyLines.generalAdviceEn,
      ...ThesyLines.annoyedLines,
      ...ThesyLines.annoyedLinesEn,
      ...ThesyLines.angryLines,
      ...ThesyLines.angryLinesEn,
    ]) {
      expect(line.length, lessThanOrEqualTo(52), reason: 'Too long: "$line"');
    }

    // AdviceBag: first tap shows nest hint, consecutive taps NEVER repeat previous line!
    final bag = AdviceBag(random: Random(42));
    var prev = bag.next(provider);
    expect(prev, ThesyLines.nestDiscoveryHint);
    for (var i = 0; i < 15; i++) {
      final cur = bag.next(provider);
      expect(cur, isNot(prev));
      prev = cur;
    }

    // Inter-tap gap model (>= 450ms = new advice; < 450ms = spam escalation)
    var fakeNow = DateTime(2026, 11, 29, 20, 0, 0);
    final ctrl = ThesyTapController(
      advice: AdviceBag(random: Random(7)),
      clock: () => fakeNow,
      random: Random(7),
    );
    addTearDown(ctrl.dispose);

    // Steady taps 700ms apart -> ALWAYS stay talking and ALWAYS change bubble!
    ctrl.onTap(provider);
    expect(ctrl.mood, ThesyMood.talking);
    final line1 = ctrl.bubble!;

    fakeNow = fakeNow.add(const Duration(milliseconds: 700));
    ctrl.onTap(provider);
    expect(ctrl.mood, ThesyMood.talking);
    final line2 = ctrl.bubble!;
    expect(line2, isNot(line1));

    fakeNow = fakeNow.add(const Duration(milliseconds: 700));
    ctrl.onTap(provider);
    expect(ctrl.mood, ThesyMood.talking);
    expect(ctrl.bubble, isNot(line2));

    // Rapid spam taps (< 450ms apart): 3 consecutive rapid gaps -> annoyed!
    for (var i = 0; i < 3; i++) {
      fakeNow = fakeNow.add(const Duration(milliseconds: 200));
      ctrl.onTap(provider);
    }
    expect(ctrl.mood, ThesyMood.annoyed);
    expect(ThesyLines.annoyedLines, contains(ctrl.bubble));

    // 3 more rapid taps (streak reaches 6) -> angry + 4-second sulk lock!
    for (var i = 0; i < 3; i++) {
      fakeNow = fakeNow.add(const Duration(milliseconds: 200));
      ctrl.onTap(provider);
    }
    expect(ctrl.mood, ThesyMood.angry);
    expect(ctrl.isSulking, true);
    final angryBubble = ctrl.bubble;
    expect(ThesyLines.angryLines, contains(angryBubble));

    // Tap during sulk keeps angry mood & increments sulkShakeTick (head-shake feedback!)
    final beforeShake = ctrl.sulkShakeTick;
    fakeNow = fakeNow.add(const Duration(seconds: 2));
    ctrl.onTap(provider);
    expect(ctrl.mood, ThesyMood.angry);
    expect(ctrl.bubble, angryBubble);
    expect(ctrl.sulkShakeTick, beforeShake + 1);
  });

  test('Balance adjustment, CSV export, preferences & resetAllData work cleanly',
      () async {
    final now = DateTime(2026, 11, 20, 14, 30);
    final provider = await createTestProvider(fixedNow: now);

    await provider.recordOpeningBalance(500000);
    expect(provider.totalBalance, 500000);

    // Adjust up (+125.000) and down (-75.000)
    final upDiff = await provider.adjustBalanceTo(625000);
    expect(upDiff, 125000);
    expect(provider.totalBalance, 625000);
    expect(provider.transactions.first.title, 'Koreksi Saldo');
    expect(provider.transactions.first.source, 'adjustment');

    final downDiff = await provider.adjustBalanceTo(550000);
    expect(downDiff, -75000);
    expect(provider.totalBalance, 550000);

    // CSV export includes UTF-8 BOM, headers, and adjustment rows
    final csv = provider.buildTransactionsCsv();
    expect(csv.startsWith('\uFEFFTanggal,Jenis,Judul,Pos,Nominal,Sumber,Catatan'), true);
    expect(csv, contains('Koreksi Saldo'));

    // Preferences persist
    await provider.setThemeMode(ThemeMode.dark);
    await provider.setHideAmounts(true);
    await provider.setNickname('Rafie');
    await provider.setThesyMotionMode('reduced');
    await provider.setThesyBubbleEnabled(false);
    await provider.incrementNestOpenCount();
    expect(provider.themeMode, ThemeMode.dark);
    expect(provider.hideAmounts, true);
    expect(provider.nickname, 'Rafie');
    expect(provider.thesyMotionMode, 'reduced');
    expect(provider.thesyBubbleEnabled, false);
    expect(provider.nestOpenCount, 1);

    // Reset wipes data and returns to onboarding
    await provider.resetAllData();
    expect(provider.transactions, isEmpty);
    expect(provider.totalBalance, 0);
    expect(provider.onboardingDone, false);
    expect(provider.themeMode, ThemeMode.light);
    expect(provider.hideAmounts, false);
  });

  testWidgets(
      'First-run guide launches once, Thesy tap shows bubble, Sarang Thesy toggles privacy/dark & opens Settings',
      (tester) async {
    final provider = await tester.runAsync(
      () => createTestProvider(guideCompleted: false),
    );
    await tester.runAsync(() => provider!.recordOpeningBalance(1500000));
    await tester.pumpWidget(ThesaurosApp(provider: provider));
    await tester.pumpAndSettle();

    // First-run guide Step 1 appears automatically -> skipping early triggers 1-time bubble reminder!
    expect(find.textContaining('Ini petimu.'), findsOneWidget);
    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();
    expect(provider!.guideVersion, FinanceProvider.currentGuideVersion);
    expect(provider.guideSkippedEarly, true);

    // Tap Thesy -> shows one-time early-skip reminder first, then consumes flag!
    await tester.tap(find.byType(BlinkingPeekMascot));
    await tester.pumpAndSettle();
    expect(find.text(ThesyLines.skippedGuideHint), findsOneWidget);
    expect(provider.guideSkippedEarly, false);

    // Open Sarang Thesy via header button -> toggle Sembunyikan Rp & Mode Gelap
    await tester.tap(find.text('Thesauros'));
    await tester.pumpAndSettle();
    expect(find.text('Sarang Thesy'), findsOneWidget);

    await tester.tap(find.text('Sembunyikan Rp'));
    await tester.pumpAndSettle();
    expect(provider.hideAmounts, true);

    await tester.tap(find.text('Mode Gelap'));
    await tester.pumpAndSettle();
    expect(provider.themeMode, ThemeMode.dark);

    // Open Pengaturan from Sarang Thesy & verify Bantuan & Panduan topics
    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Sesuaikan Saldo Aktual'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Cara mengatur alokasi modal'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Cara mengatur alokasi modal'));
    await tester.pumpAndSettle();
    expect(find.text('Export Transaksi (CSV)'), findsOneWidget);
    expect(find.text('Hapus Semua Data'), findsOneWidget);
    expect(find.text('Kenalan dengan Beranda'), findsOneWidget);
    expect(find.text('Cara mengatur alokasi modal'), findsOneWidget);

    // Launch Alokasi mini-tour from Settings -> switches to Alokasi & shows "Tutup" (replay mode!)
    await tester.tap(find.text('Cara mengatur alokasi modal'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Atur modal periode dan tanggal gajian'), findsOneWidget);
    expect(find.text('Tutup'), findsOneWidget);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    // Open Custom Preset Builder ("+ Kustom") right from Alokasi preset row
    expect(find.text('+ Kustom'), findsOneWidget);
    await tester.tap(find.text('+ Kustom'));
    await tester.pumpAndSettle();
    expect(find.text('Pola Alokasi Kustom'), findsOneWidget);
    expect(find.text('+ Tambah Pos'), findsOneWidget);
    expect(find.text('Bagi Rata 100%'), findsOneWidget);

    // Let async preference writes settle cleanly before in-memory DB teardown
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
  });

  test('applyCustomBuckets creates custom preset, sets kustom key & preserves history',
      () async {
    final now = DateTime(2026, 11, 20);
    final provider = await createTestProvider(fixedNow: now);
    final oldFoodId = provider.buckets.first.id!;

    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.expense,
        amount: 50000,
        walletId: provider.primaryWalletId,
        bucketId: oldFoodId,
        title: 'Bakso',
        date: now,
      ),
    );

    await provider.applyCustomBuckets([
      AllocationBucket(
        name: 'Keluarga',
        percentage: 40,
        colorValue: 0xFF7B9449,
        iconCodePoint: Icons.home_rounded.codePoint,
        sortOrder: 0,
      ),
      AllocationBucket(
        name: 'Hobi & Ngopi',
        percentage: 25,
        colorValue: 0xFF8C6239,
        iconCodePoint: Icons.auto_awesome_rounded.codePoint,
        sortOrder: 1,
      ),
      AllocationBucket(
        name: 'Tabungan Masa Depan',
        percentage: 35,
        colorValue: 0xFF3E635B,
        iconCodePoint: Icons.savings_rounded.codePoint,
        sortOrder: 2,
        isSaving: true,
      ),
    ]);

    expect(provider.activePresetKey, 'kustom');
    expect(provider.buckets.length, 3);
    expect(provider.totalAllocatedPercentage, 100);
    expect(provider.buckets[0].name, 'Keluarga');
    expect(provider.buckets[2].isSaving, true);
    // Prior transaction keeps its archived bucket label intact
    expect(provider.bucketById(oldFoodId)?.name, 'Makan & Minum');
  });

  test('Default languageMode is system and resolves against device locale',
      () async {
    final enSystemProvider = await createTestProvider(
      languageMode: null, // tests true default in fresh DB!
      localeProvider: () => const Locale('en', 'US'),
    );
    expect(enSystemProvider.languageMode, 'system');
    expect(enSystemProvider.isEnglish, true);
    expect(enSystemProvider.strings.currentBalance, 'Current Balance');

    final idSystemProvider = await createTestProvider(
      languageMode: null,
      localeProvider: () => const Locale('id', 'ID'),
    );
    expect(idSystemProvider.languageMode, 'system');
    expect(idSystemProvider.isEnglish, false);
    expect(idSystemProvider.strings.currentBalance, 'Saldo Saat Ini');

    // Legacy Android JVM Indonesian code "in" also resolves to Indonesian
    final legacyInProvider = await createTestProvider(
      languageMode: null,
      localeProvider: () => const Locale('in', 'ID'),
    );
    expect(legacyInProvider.isEnglish, false);

    // Explicit overrides work regardless of device locale
    await idSystemProvider.setLanguageMode('en');
    expect(idSystemProvider.isEnglish, true);
    expect(AppFormatters.compactRupiah(1500000, isEn: true), 'Rp 1.5M');
    expect(AppFormatters.compactRupiah(25000, isEn: true), 'Rp 25K');

    await idSystemProvider.setLanguageMode('id');
    expect(idSystemProvider.isEnglish, false);

    await idSystemProvider.setLanguageMode('system');
    expect(idSystemProvider.languageMode, 'system');
    expect(idSystemProvider.isEnglish, false);
  });

  testWidgets(
      'Beranda renders ALL 5+ custom buckets (including Lain-lain) and Settings live-switches to English',
      (tester) async {
    final provider = await tester.runAsync(
      () => createTestProvider(
        fixedNow: DateTime(2026, 11, 20),
        localeProvider: () => const Locale('id', 'ID'),
      ),
    );
    await tester.runAsync(() async {
      await provider!.recordOpeningBalance(2000000);
      await provider.updateCapitalConfig(
        manualCapital: 2000000,
        useActualIncome: false,
      );
      await provider.applyCustomBuckets([
        AllocationBucket(
          name: 'Kebutuhan Pokok',
          percentage: 40,
          colorValue: 0xFF1C1D1A,
          iconCodePoint: Icons.shopping_bag_rounded.codePoint,
          sortOrder: 0,
        ),
        AllocationBucket(
          name: 'Makan Minum',
          percentage: 20,
          colorValue: 0xFF7B9449,
          iconCodePoint: Icons.restaurant_rounded.codePoint,
          sortOrder: 1,
        ),
        AllocationBucket(
          name: 'Tabungan & Investasi',
          percentage: 25,
          colorValue: 0xFF3E635B,
          iconCodePoint: Icons.savings_rounded.codePoint,
          sortOrder: 2,
          isSaving: true,
        ),
        AllocationBucket(
          name: 'Hiburan',
          percentage: 10,
          colorValue: 0xFF5A6577,
          iconCodePoint: Icons.auto_awesome_rounded.codePoint,
          sortOrder: 3,
        ),
        AllocationBucket(
          name: 'Lain-lain',
          percentage: 5,
          colorValue: 0xFFA85442,
          iconCodePoint: Icons.category_rounded.codePoint,
          sortOrder: 4,
        ),
      ]);
    });

    await tester.pumpWidget(ThesaurosApp(provider: provider));
    await tester.pumpAndSettle();

    // All 5 custom buckets — including 5th bucket "Lain-lain" — are visible on Beranda!
    expect(find.textContaining('Kebutuhan Pokok'), findsOneWidget);
    expect(find.textContaining('Hiburan'), findsOneWidget);
    expect(find.textContaining('Lain-lain · 5%'), findsOneWidget);

    // Open Sarang Thesy -> Pengaturan -> switch language to English
    await tester.tap(find.text('Thesauros'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Bahasa Aplikasi'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    // Settings updates immediately to English
    expect(provider!.languageMode, 'en');
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('App Language'), findsOneWidget);

    // Navigate back to Home -> dock and Beranda are in English too
    Navigator.of(tester.element(find.text('Settings'))).popUntil((r) => r.isFirst);
    await tester.pumpAndSettle();
    expect(find.text('Current Balance'), findsOneWidget);
    expect(find.text('Budget Allocation'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Budget'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);

    // Tap Thesy -> English advice bubble appears (non-empty & English)!
    await tester.tap(find.byType(BlinkingPeekMascot));
    await tester.pumpAndSettle();
    final bubbleWidget = tester.widget<ThesySpeechBubble>(
      find.byType(ThesySpeechBubble),
    );
    expect(bubbleWidget.text, isNotNull);
    expect(bubbleWidget.text, isNotEmpty);
    expect(
      ThesyLines.generalAdvice.contains(bubbleWidget.text),
      isFalse,
      reason: 'Expected English advice, got Indonesian: ${bubbleWidget.text}',
    );

    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
  });
}
