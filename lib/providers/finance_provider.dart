import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/allocation_bucket.dart';
import '../models/capital_config.dart';
import '../models/transaction_item.dart';
import '../models/wallet.dart';
import '../services/database_service.dart';
import '../services/spending_map_service.dart';
import '../services/widget_sync_service.dart';
import '../utils/formatters.dart';

enum HeroMood {
  negativeBalance,
  overBudget,
  runningLow,
  empty,
  safe,
}

sealed class FinanceEvent {
  const FinanceEvent();
}

class ExpenseAddedEvent extends FinanceEvent {
  final double amount;
  final bool crossed80;
  final bool crossed100;
  final String? bucketName;
  final int? remainingPercent;

  const ExpenseAddedEvent({
    required this.amount,
    this.crossed80 = false,
    this.crossed100 = false,
    this.bucketName,
    this.remainingPercent,
  });
}

class IncomeAddedEvent extends FinanceEvent {
  final double amount;
  const IncomeAddedEvent(this.amount);
}

class BucketProgress {
  final AllocationBucket bucket;
  final double allocated;
  final double spent;

  const BucketProgress({
    required this.bucket,
    required this.allocated,
    required this.spent,
  });

  double get remaining => allocated - spent;

  double get usageRatio {
    if (allocated <= 0) return spent > 0 ? 1.0 : 0.0;
    return (spent / allocated).clamp(0.0, 1.5);
  }

  /// Strictly over the allocated amount (shows "Lebih Rp X").
  bool get isOverBudget => allocated > 0 && spent > allocated;

  /// Reached or exceeded 100% of allocated amount ("Jebol").
  bool get isDepleted => allocated > 0 && spent >= allocated;

  /// Between 80% and <100% of allocated amount ("Menipis").
  bool get isRunningLow =>
      allocated > 0 && !isDepleted && (spent / allocated) >= 0.8;
}

class SpendBreakdownItem {
  final int? bucketId;
  final String name;
  final double spent;
  final Color color;

  const SpendBreakdownItem({
    required this.bucketId,
    required this.name,
    required this.spent,
    required this.color,
  });
}

class PeriodRecap {
  final String periodKey;
  final String periodLabel;
  final double income;
  final double expense;
  final double effectiveCapital;
  final double baseAmount;
  final double savedAmount;
  final bool usedManualCapital;
  final int txCount;

  const PeriodRecap({
    required this.periodKey,
    required this.periodLabel,
    required this.income,
    required this.expense,
    required this.effectiveCapital,
    required this.baseAmount,
    required this.savedAmount,
    required this.usedManualCapital,
    required this.txCount,
  });

  double get savingsRate =>
      baseAmount > 0 ? (savedAmount / baseAmount) * 100.0 : 0.0;
}

class FinanceProvider extends ChangeNotifier {
  final DatabaseService _db;
  final DateTime Function() _nowProvider;
  final Locale Function()? _localeProvider;
  final _eventController = StreamController<FinanceEvent>.broadcast();

  Stream<FinanceEvent> get events => _eventController.stream;

  FinanceProvider({
    DatabaseService? databaseService,
    DateTime Function()? nowProvider,
    Locale Function()? localeProvider,
  })  : _db = databaseService ?? DatabaseService(),
        _nowProvider = nowProvider ?? DateTime.now,
        _localeProvider = localeProvider;

  @override
  void dispose() {
    _eventController.close();
    super.dispose();
  }

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _onboardingDone = false;
  bool get onboardingDone => _onboardingDone;

  String _activePresetKey = 'default';
  String get activePresetKey => _activePresetKey;

  int _periodStartDay = 1;
  int get periodStartDay => _periodStartDay;

  bool _recapNotifEnabled = true;
  bool get recapNotifEnabled => _recapNotifEnabled;

  bool _autoCaptureEnabled = false;
  bool get autoCaptureEnabled => _autoCaptureEnabled;

  static const int currentGuideVersion = 1;

  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  /// `'system'` (default) | `'id'` | `'en'`
  String _languageMode = 'system';
  String get languageMode => _languageMode;

  bool get isEnglish {
    if (_languageMode == 'en') return true;
    if (_languageMode == 'id') return false;
    final locale = _localeProvider != null
        ? _localeProvider()
        : WidgetsBinding.instance.platformDispatcher.locale;
    final code = locale.languageCode.toLowerCase();
    return code != 'id' && code != 'in';
  }

  AppStrings get strings => AppStrings(isEnglish);

  bool _hideAmounts = false;
  bool get hideAmounts => _hideAmounts;

  String _nickname = '';
  String get nickname => _nickname;

  bool _thesyBubbleEnabled = true;
  bool get thesyBubbleEnabled => _thesyBubbleEnabled;

  /// `'normal'` | `'reduced'` | `'hidden'`
  String _thesyMotionMode = 'normal';
  String get thesyMotionMode => _thesyMotionMode;

  int _nestOpenCount = 0;
  int get nestOpenCount => _nestOpenCount;

  int _guideVersion = 0;
  int get guideVersion => _guideVersion;
  bool get shouldShowFirstRunGuide =>
      _onboardingDone && _guideVersion < currentGuideVersion;

  bool _guideSkippedEarly = false;
  bool get guideSkippedEarly => _guideSkippedEarly;

  String? _lastDismissedRecapPeriod;
  PeriodRecap? _previousPeriodRecap;

  int? _lastBucketId;
  int? get lastBucketId {
    if (_lastBucketId == null) return null;
    final stillActive = _allBuckets.any(
      (b) => b.id == _lastBucketId && !b.archived && !b.isSystem,
    );
    return stillActive ? _lastBucketId : null;
  }

  static const List<int> defaultAdminFeePresets = [0, 1000, 2500, 6500];
  List<int> _adminFeePresets = List<int>.from(defaultAdminFeePresets);
  List<int> get adminFeePresets => List.unmodifiable(_adminFeePresets);

  late DateTime _selectedMonth = DateTime(
    _nowProvider().year,
    _nowProvider().month,
    1,
  );
  DateTime get selectedMonth => _selectedMonth;

  DateTime get now => _nowProvider();

  String get selectedPeriodKey => AppFormatters.monthKey(_selectedMonth);
  String get selectedPeriodLabel => AppFormatters.periodLabel(
        _selectedMonth,
        _periodStartDay,
        isEn: isEnglish,
      );

  DateTime get selectedPeriodStart =>
      AppFormatters.periodStart(_selectedMonth, _periodStartDay);
  DateTime get selectedPeriodEnd =>
      AppFormatters.periodEnd(_selectedMonth, _periodStartDay);

  DateTime get defaultDateForSelectedPeriod =>
      AppFormatters.defaultDateForPeriod(
        _selectedMonth,
        _periodStartDay,
        _nowProvider(),
      );

  List<Wallet> _wallets = [];
  int get primaryWalletId =>
      _wallets.isNotEmpty ? (_wallets.first.id ?? 1) : 1;

  List<AllocationBucket> _allBuckets = [];
  Map<int, double> _periodAllocations = {};

  /// Currently active (non-archived, non-system) buckets for assigning new expenses.
  List<AllocationBucket> get selectableBuckets => List.unmodifiable(
        _allBuckets.where((b) => !b.archived && !b.isSystem),
      );

  /// System bucket for transfer admin fees (`is_system = 1`), if present.
  AllocationBucket? get adminFeeBucket {
    for (final b in _allBuckets) {
      if (b.isSystem) return b;
    }
    return null;
  }

  /// Buckets + percentages effective for the currently selected period (excludes system buckets).
  List<AllocationBucket> get buckets {
    if (_periodAllocations.isEmpty) {
      return selectableBuckets;
    }
    final result = <AllocationBucket>[];
    for (final b in _allBuckets) {
      if (b.isSystem) continue;
      if (b.id != null && _periodAllocations.containsKey(b.id)) {
        result.add(b.copyWith(percentage: _periodAllocations[b.id]!));
      }
    }
    result.sort((a, b) {
      final cmp = a.sortOrder.compareTo(b.sortOrder);
      if (cmp != 0) return cmp;
      return (a.id ?? 0).compareTo(b.id ?? 0);
    });
    return List.unmodifiable(result);
  }

  List<TransactionItem> _transactions = [];
  List<TransactionItem> get transactions => List.unmodifiable(_transactions);

  CapitalConfig _capitalConfig = CapitalConfig(
    monthKey: AppFormatters.monthKey(DateTime.now()),
    manualCapital: 0,
    useActualIncome: true,
  );
  CapitalConfig get capitalConfig => _capitalConfig;

  // Cached per-period derived metrics
  List<TransactionItem> _cachedPeriodTransactions = [];
  double _cachedPeriodIncome = 0;
  double _cachedPeriodOpening = 0;
  double _cachedPeriodExpense = 0;
  double _cachedSpendableExpense = 0;
  Map<int, double> _cachedSpentByBucket = {};
  double _cachedSpentWithoutBucket = 0;
  SpendingMap _cachedSpendingMap = SpendingMap.empty;

  SpendingMap get spendingMap => _cachedSpendingMap;

  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final startDayStr = await _db.getSetting('period_start_day');
      _periodStartDay = AppFormatters.clampStartDay(
        int.tryParse(startDayStr ?? '') ?? 1,
      );
      _selectedMonth = AppFormatters.periodAnchorForDate(
        _nowProvider(),
        _periodStartDay,
      );
      await _reloadAll();
      await WidgetSyncService.refresh();
      await WidgetSyncService.syncRecapSchedule(
        requestPermission: _onboardingDone && _recapNotifEnabled,
      );
    } catch (e) {
      _errorMessage = 'Gagal membuka database lokal.\n($e)';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Silently reloads from SQLite when app resumes (e.g. after recording
  /// an expense from the Android Home Screen Widget).
  Future<void> refreshFromStorage() async {
    if (_isLoading) return;
    try {
      final startDayStr = await _db.getSetting('period_start_day');
      _periodStartDay = AppFormatters.clampStartDay(
        int.tryParse(startDayStr ?? '') ?? 1,
      );
      await _reloadAll();
      notifyListeners();
      await WidgetSyncService.refresh();
    } catch (_) {
      // Preserve current UI state on transient storage errors.
    }
  }

  Future<void> _reloadAll() async {
    _wallets = await _db.getWallets();
    _allBuckets = await _db.getBuckets(includeArchived: true);
    _transactions = await _db.getTransactions();
    _capitalConfig = await _db.getCapitalConfig(selectedPeriodKey);
    _periodAllocations = await _db.getPeriodAllocations(selectedPeriodKey);
    _onboardingDone = (await _db.getSetting('onboarding_done')) == '1';
    _activePresetKey = (await _db.getSetting('active_preset_key')) ?? 'default';
    final recapFlag = await _db.getSetting('recap_notif_enabled');
    _recapNotifEnabled = recapFlag != '0';
    final autoCaptureFlag = await _db.getSetting('auto_capture_enabled');
    _autoCaptureEnabled = autoCaptureFlag == '1';
    final themeStr = await _db.getSetting('theme_mode');
    _themeMode = switch (themeStr) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
    final langStr = await _db.getSetting('language_mode');
    _languageMode = (langStr == 'id' || langStr == 'en' || langStr == 'system')
        ? langStr!
        : 'system';
    _hideAmounts = (await _db.getSetting('hide_amounts')) == '1';
    _nickname = (await _db.getSetting('nickname')) ?? '';
    _thesyBubbleEnabled = (await _db.getSetting('thesy_bubble_enabled')) != '0';
    final motionStr = await _db.getSetting('thesy_motion_mode');
    _thesyMotionMode =
        (motionStr == 'reduced' || motionStr == 'hidden') ? motionStr! : 'normal';
    _nestOpenCount =
        int.tryParse((await _db.getSetting('nest_open_count')) ?? '') ?? 0;
    _guideVersion =
        int.tryParse((await _db.getSetting('guide_version')) ?? '') ?? 0;
    _guideSkippedEarly =
        (await _db.getSetting('guide_skipped_early')) == '1';
    _lastDismissedRecapPeriod =
        await _db.getSetting('last_recap_dismissed_period');
    final lastBucketStr = await _db.getSetting('last_bucket_id');
    _lastBucketId = int.tryParse(lastBucketStr ?? '');
    final feePresetsStr = await _db.getSetting('admin_fee_presets');
    _adminFeePresets = _parseAdminFeePresets(feePresetsStr);
    _recomputePeriodCache();
    await _recomputePreviousPeriodRecap();
  }

  List<int> _parseAdminFeePresets(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return List<int>.from(defaultAdminFeePresets);
    }
    final parsed = <int>[];
    for (final part in raw.split(',')) {
      final n = int.tryParse(part.replaceAll(RegExp(r'[^0-9]'), ''));
      if (n != null && !parsed.contains(n)) {
        parsed.add(n);
      }
    }
    if (parsed.isEmpty) return List<int>.from(defaultAdminFeePresets);
    parsed.sort();
    return parsed;
  }

  Future<void> setAdminFeePresets(List<int> presets) async {
    final cleaned = <int>[];
    for (final p in presets) {
      if (p >= 0 && !cleaned.contains(p)) cleaned.add(p);
    }
    if (cleaned.isEmpty) {
      cleaned.addAll(defaultAdminFeePresets);
    }
    cleaned.sort();
    _adminFeePresets = cleaned;
    await _db.setSetting('admin_fee_presets', cleaned.join(','));
    notifyListeners();
  }

  Future<void> _recomputePreviousPeriodRecap() async {
    final currentAnchor = AppFormatters.periodAnchorForDate(
      _nowProvider(),
      _periodStartDay,
    );
    final prevAnchor = DateTime(currentAnchor.year, currentAnchor.month - 1, 1);
    final prevKey = AppFormatters.monthKey(prevAnchor);
    final prevLabel = AppFormatters.periodLabel(
      prevAnchor,
      _periodStartDay,
      isEn: isEnglish,
    );

    double income = 0;
    double opening = 0;
    double expense = 0;
    int txCount = 0;
    for (final t in _transactions) {
      if (!AppFormatters.isDateInPeriod(t.date, prevAnchor, _periodStartDay)) {
        continue;
      }
      if (t.source == 'adjustment' || t.type == TransactionType.transfer) {
        continue;
      }
      txCount++;
      if (t.type == TransactionType.income) {
        if (t.isOpening) {
          opening += t.amount;
        } else {
          income += t.amount;
        }
      } else if (t.type == TransactionType.expense) {
        expense += t.amount;
      }
    }

    if (txCount == 0) {
      _previousPeriodRecap = null;
      return;
    }

    final prevConfig = await _db.getCapitalConfig(prevKey);
    final effectiveCap = prevConfig.useActualIncome
        ? (income > 0 ? income : opening)
        : prevConfig.manualCapital;
    final baseAmount = income > 0 ? income : effectiveCap;
    final savedAmount = baseAmount - expense;

    _previousPeriodRecap = PeriodRecap(
      periodKey: prevKey,
      periodLabel: prevLabel,
      income: income,
      expense: expense,
      effectiveCapital: effectiveCap,
      baseAmount: baseAmount,
      savedAmount: savedAmount,
      usedManualCapital: !prevConfig.useActualIncome && income == 0,
      txCount: txCount,
    );
  }

  String get currentPeriodKey => AppFormatters.monthKey(
        AppFormatters.periodAnchorForDate(_nowProvider(), _periodStartDay),
      );

  /// Shows the previous period's savings recap banner on Beranda when viewing
  /// the current period and the user hasn't dismissed it yet.
  PeriodRecap? get visiblePreviousPeriodRecap {
    final recap = _previousPeriodRecap;
    if (recap == null || recap.txCount <= 0) return null;
    if (selectedPeriodKey != currentPeriodKey) return null;
    if (_lastDismissedRecapPeriod == recap.periodKey) return null;
    return recap;
  }

  Future<void> dismissPreviousPeriodRecap() async {
    final recap = _previousPeriodRecap;
    if (recap == null) return;
    _lastDismissedRecapPeriod = recap.periodKey;
    await _db.setSetting('last_recap_dismissed_period', recap.periodKey);
    notifyListeners();
  }

  Future<void> setRecapNotifEnabled(bool enabled) async {
    _recapNotifEnabled = enabled;
    await _db.setSetting('recap_notif_enabled', enabled ? '1' : '0');
    notifyListeners();
    await WidgetSyncService.syncRecapSchedule(requestPermission: enabled);
  }

  Future<void> setAutoCaptureEnabled(bool enabled) async {
    _autoCaptureEnabled = enabled;
    await _db.setSetting('auto_capture_enabled', enabled ? '1' : '0');
    notifyListeners();
  }

  Set<String> get periodKeysWithTransactions {
    final keys = <String>{};
    for (final t in _transactions) {
      final anchor = AppFormatters.periodAnchorForDate(t.date, _periodStartDay);
      keys.add(AppFormatters.monthKey(anchor));
    }
    return keys;
  }

  /// Expenses in the selected period that don't have a bucket assigned yet
  /// (including auto-captured bank/e-wallet notifications).
  List<TransactionItem> get uncategorizedPeriodExpenses =>
      _cachedPeriodTransactions
          .where(
            (t) =>
                t.type == TransactionType.expense &&
                t.bucketId == null &&
                t.source != 'adjustment',
          )
          .toList();

  /// Finds a possible duplicate (same amount within ±15 minutes) from manual
  /// entry or another bank/e-wallet source so the UI can flag it cleanly.
  TransactionItem? findPossibleDuplicate(TransactionItem target) {
    for (final other in _cachedPeriodTransactions) {
      if (other.id == target.id) continue;
      if (other.source == 'adjustment') continue;
      if (other.type != TransactionType.expense) continue;
      if (other.amount.round() != target.amount.round()) continue;
      final diffMinutes = target.date.difference(other.date).inMinutes.abs();
      if (diffMinutes <= 15) {
        return other;
      }
    }
    return null;
  }

  Future<void> assignBucketToTransaction(
    TransactionItem item,
    int bucketId,
  ) async {
    await editTransaction(item, item.copyWith(bucketId: bucketId));
  }

  /// Converts an auto-captured expense that was actually a transfer between
  /// the user's own accounts into a net-zero [TransactionType.transfer].
  Future<void> convertAutoExpenseToTransfer(TransactionItem item) async {
    await editTransaction(
      item,
      item.copyWith(
        type: TransactionType.transfer,
        toWalletId: primaryWalletId,
        clearBucketId: true,
      ),
    );
  }

  Future<void> jumpToPeriodKey(String periodKey) async {
    if (periodKey == selectedPeriodKey) return;
    final parts = periodKey.split('-');
    if (parts.length != 2) return;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) return;
    _selectedMonth = DateTime(year, month, 1);
    _capitalConfig = await _db.getCapitalConfig(selectedPeriodKey);
    _periodAllocations = await _db.getPeriodAllocations(selectedPeriodKey);
    _recomputePeriodCache();
    notifyListeners();
  }

  void _recomputePeriodCache() {
    final periodTx = <TransactionItem>[];
    double income = 0;
    double opening = 0;
    double expense = 0;
    double spendableExpense = 0;
    final spentByBucket = <int, double>{};
    double spentUncat = 0;

    for (final t in _transactions) {
      if (!AppFormatters.isDateInPeriod(
        t.date,
        _selectedMonth,
        _periodStartDay,
      )) {
        continue;
      }
      periodTx.add(t);
      if (t.source == 'adjustment' || t.type == TransactionType.transfer) {
        continue;
      }
      if (t.type == TransactionType.income) {
        if (t.isOpening) {
          opening += t.amount;
        } else {
          income += t.amount;
        }
      } else if (t.type == TransactionType.expense) {
        expense += t.amount;
        final b = bucketById(t.bucketId);
        if (b == null || !b.isSaving) {
          spendableExpense += t.amount;
        }
        if (t.bucketId != null) {
          spentByBucket[t.bucketId!] =
              (spentByBucket[t.bucketId!] ?? 0) + t.amount;
        } else {
          spentUncat += t.amount;
        }
      }
    }

    _cachedPeriodTransactions = List.unmodifiable(periodTx);
    _cachedPeriodIncome = income;
    _cachedPeriodOpening = opening;
    _cachedPeriodExpense = expense;
    _cachedSpendableExpense = spendableExpense;
    _cachedSpentByBucket = spentByBucket;
    _cachedSpentWithoutBucket = spentUncat;

    // Cache Peta Pengeluaran once per state mutation (never recomputed in build)
    final prevAnchor = DateTime(_selectedMonth.year, _selectedMonth.month - 1, 1);
    final prevPeriodTx = _transactions
        .where(
          (t) => AppFormatters.isDateInPeriod(t.date, prevAnchor, _periodStartDay),
        )
        .toList(growable: false);

    _cachedSpendingMap = SpendingMapService.compute(
      periodTransactions: _cachedPeriodTransactions,
      previousPeriodTransactions: prevPeriodTx,
      periodBuckets: buckets,
      allBuckets: _allBuckets,
      effectiveCapital: effectiveCapital,
      periodStart: selectedPeriodStart,
      periodEnd: selectedPeriodEnd,
      isEnglish: isEnglish,
    );
  }

  /// Last 4 periods (oldest -> selected) spent total for a given bucketId (null = Tanpa Pos).
  List<({String label, double spent})> bucketHistoryLast4Periods(int? bucketId) {
    final result = <({String label, double spent})>[];
    for (var offset = -3; offset <= 0; offset++) {
      final anchor = DateTime(_selectedMonth.year, _selectedMonth.month + offset, 1);
      final label = AppFormatters.shortMonths(isEn: isEnglish)[anchor.month - 1];
      double sum = 0;
      for (final t in _transactions) {
        if (!SpendingMapService.isCountableExpense(t)) continue;
        if (t.bucketId != bucketId) continue;
        if (AppFormatters.isDateInPeriod(t.date, anchor, _periodStartDay)) {
          sum += t.amount;
        }
      }
      result.add((label: label, spent: sum));
    }
    return result;
  }

  /// Freezes the current active allocation percentages into [periodKey] if no
  /// explicit snapshot exists for it yet, so future edits never alter history.
  Future<void> _freezePeriodSnapshotIfMissing(String periodKey) async {
    final exists = await _db.hasExactPeriodAllocations(periodKey);
    if (exists) return;
    final currentMap = <int, double>{};
    for (final b in buckets) {
      if (b.id != null) {
        currentMap[b.id!] = b.percentage;
      }
    }
    if (currentMap.isNotEmpty) {
      await _db.savePeriodAllocations(periodKey, currentMap);
    }
  }

  Future<void> completeOnboarding({
    double initialManualCapital = 0,
    String? presetKey,
    bool applyToNextPeriod = false,
  }) async {
    if (applyToNextPeriod) {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1);
      _capitalConfig = await _db.getCapitalConfig(selectedPeriodKey);
      _periodAllocations = await _db.getPeriodAllocations(selectedPeriodKey);
    }
    if (presetKey != null && presetKey != 'default') {
      await applyPreset(presetKey);
    }
    if (initialManualCapital > 0) {
      await recordOpeningBalance(
        initialManualCapital,
        date: defaultDateForSelectedPeriod,
      );
      await updateCapitalConfig(
        manualCapital: initialManualCapital,
        useActualIncome: false,
      );
    }
    _onboardingDone = true;
    await _db.setSetting('onboarding_done', '1');
    notifyListeners();
    await WidgetSyncService.refresh();
    await WidgetSyncService.syncRecapSchedule(
      requestPermission: _recapNotifEnabled,
    );
  }

  /// Records an opening balance transaction (`isOpening = true`) so it fills
  /// `totalBalance` without inflating period "Pemasukan" stats.
  Future<void> recordOpeningBalance(double amount, {DateTime? date}) async {
    if (amount <= 0) return;
    await addTransaction(
      TransactionItem(
        type: TransactionType.income,
        amount: amount.roundToDouble(),
        walletId: primaryWalletId,
        title: strings.openingBalance,
        date: date ?? defaultDateForSelectedPeriod,
        isOpening: true,
        source: 'opening',
      ),
    );
  }

  Future<void> changeMonth(int deltaMonths) async {
    _selectedMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + deltaMonths,
      1,
    );
    _capitalConfig = await _db.getCapitalConfig(selectedPeriodKey);
    _periodAllocations = await _db.getPeriodAllocations(selectedPeriodKey);
    _recomputePeriodCache();
    notifyListeners();
  }

  Future<void> setPeriodStartDay(int startDay) async {
    final clamped = AppFormatters.clampStartDay(startDay);
    _periodStartDay = clamped;
    await _db.setSetting('period_start_day', clamped.toString());
    _selectedMonth = AppFormatters.periodAnchorForDate(
      _nowProvider(),
      _periodStartDay,
    );
    _capitalConfig = await _db.getCapitalConfig(selectedPeriodKey);
    _periodAllocations = await _db.getPeriodAllocations(selectedPeriodKey);
    _recomputePeriodCache();
    await _recomputePreviousPeriodRecap();
    notifyListeners();
    await WidgetSyncService.refresh();
    await WidgetSyncService.syncRecapSchedule();
  }

  // --- Computed Metrics (Unified Single Chest) ---

  double get totalBalance =>
      _wallets.fold(0.0, (sum, w) => sum + w.balance);

  List<TransactionItem> get monthlyTransactions => _cachedPeriodTransactions;

  double get monthlyIncome => _cachedPeriodIncome;

  double get monthlyExpense => _cachedPeriodExpense;

  double get monthlyNet => _cachedPeriodIncome - _cachedPeriodExpense;

  double get effectiveCapital {
    if (_capitalConfig.useActualIncome) {
      return _cachedPeriodIncome > 0
          ? _cachedPeriodIncome
          : _cachedPeriodOpening;
    }
    return _capitalConfig.manualCapital;
  }

  /// Amount of planned modal that has not yet been recorded in actual balance.
  double get unrecordedCapitalGap {
    if (effectiveCapital <= 0) return 0;
    final accountedFunds =
        (totalBalance > 0 ? totalBalance : 0.0) + monthlyExpense;
    final gap = effectiveCapital - accountedFunds;
    return gap >= 1 ? gap : 0;
  }

  double get totalAllocatedPercentage =>
      buckets.fold(0.0, (sum, b) => sum + b.percentage);

  double get remainingPercentage => 100.0 - totalAllocatedPercentage;

  double get unallocatedCapital {
    if (effectiveCapital <= 0 || remainingPercentage <= 0) return 0;
    return effectiveCapital * (remainingPercentage / 100.0);
  }

  bool get hasSavingBucket => buckets.any((b) => b.isSaving);

  double get savingAllocatedAmount {
    if (effectiveCapital <= 0) return 0;
    return buckets
        .where((b) => b.isSaving)
        .fold(0.0, (sum, b) => sum + b.allocatedAmount(effectiveCapital));
  }

  /// Spendable budget excluding buckets flagged as Savings (`isSaving == true`).
  double get spendableCapital =>
      (effectiveCapital - savingAllocatedAmount).clamp(0.0, double.infinity);

  int get remainingDaysInPeriod => AppFormatters.remainingDaysInPeriod(
        _selectedMonth,
        _periodStartDay,
        _nowProvider(),
      );

  bool get isPastPeriod => remainingDaysInPeriod == 0;

  double get remainingPeriodBudget =>
      (effectiveCapital - monthlyExpense).clamp(0.0, double.infinity);

  /// Remaining spendable budget: excludes savings buckets AND never exceeds real `totalBalance`.
  double get remainingSpendableBudget {
    if (effectiveCapital <= 0 || totalBalance <= 0) return 0;
    final raw = (spendableCapital - _cachedSpendableExpense)
        .clamp(0.0, double.infinity);
    return raw < totalBalance ? raw : totalBalance;
  }

  double get safeDailySpend {
    if (effectiveCapital <= 0 || remainingDaysInPeriod <= 0) return 0;
    return remainingSpendableBudget / remainingDaysInPeriod;
  }

  double get spentWithoutBucket => _cachedSpentWithoutBucket;

  double spentForBucket(int bucketId) => _cachedSpentByBucket[bucketId] ?? 0.0;

  List<BucketProgress> get bucketProgressList {
    final base = effectiveCapital;
    return buckets.map((b) {
      final allocated = b.allocatedAmount(base);
      final spent = b.id != null ? spentForBucket(b.id!) : 0.0;
      return BucketProgress(
        bucket: b,
        allocated: allocated,
        spent: spent,
      );
    }).toList();
  }

  bool get hasOverBudgetBucket =>
      bucketProgressList.any((bp) => bp.isDepleted);

  bool get hasRunningLowBucket =>
      bucketProgressList.any((bp) => bp.isRunningLow);

  HeroMood get heroMood {
    if (totalBalance < 0) return HeroMood.negativeBalance;
    final list = bucketProgressList;
    if (list.any((bp) => bp.isDepleted)) return HeroMood.overBudget;
    if (list.any((bp) => bp.isRunningLow)) return HeroMood.runningLow;
    if (totalBalance == 0 &&
        monthlyIncome == 0 &&
        monthlyExpense == 0 &&
        effectiveCapital <= 0) {
      return HeroMood.empty;
    }
    return HeroMood.safe;
  }

  /// Complete expense breakdown for the period (including archived buckets &
  /// uncategorized expenses so percentages sum to 100%).
  List<SpendBreakdownItem> get spendingBreakdown {
    final items = <SpendBreakdownItem>[];
    for (final entry in _cachedSpentByBucket.entries) {
      if (entry.value <= 0) continue;
      final bucket = bucketById(entry.key);
      items.add(
        SpendBreakdownItem(
          bucketId: entry.key,
          name: bucket?.name ?? strings.archivedBucket,
          spent: entry.value,
          color: bucket != null
              ? Color(bucket.colorValue)
              : const Color(0xFF6F6E67),
        ),
      );
    }
    if (_cachedSpentWithoutBucket > 0) {
      items.add(
        SpendBreakdownItem(
          bucketId: null,
          name: strings.noBucket,
          spent: _cachedSpentWithoutBucket,
          color: const Color(0xFF5A6577),
        ),
      );
    }
    items.sort((a, b) => b.spent.compareTo(a.spent));
    return items;
  }

  SpendBreakdownItem? get topExpenseItem {
    final list = spendingBreakdown;
    return list.isEmpty ? null : list.first;
  }

  BucketProgress? get topExpenseBucket {
    final withSpend = bucketProgressList.where((bp) => bp.spent > 0).toList();
    if (withSpend.isEmpty) return null;
    withSpend.sort((a, b) => b.spent.compareTo(a.spent));
    return withSpend.first;
  }

  /// Looks up any bucket by id (including archived ones so Riwayat never loses names).
  AllocationBucket? bucketById(int? id) {
    if (id == null) return null;
    for (final b in _allBuckets) {
      if (b.id == id) return b;
    }
    return null;
  }

  // --- Capital / Modal Config ---

  Future<void> updateCapitalConfig({
    required double manualCapital,
    required bool useActualIncome,
  }) async {
    final updated = CapitalConfig(
      monthKey: selectedPeriodKey,
      manualCapital: manualCapital.roundToDouble(),
      useActualIncome: useActualIncome,
    );
    await _db.upsertCapitalConfig(updated);
    _capitalConfig = updated;
    _recomputePeriodCache();
    notifyListeners();
    await WidgetSyncService.refresh();
  }

  // --- Allocation Buckets & Presets (Per-Period Safe, Soft-Archive) ---

  Future<void> addBucket(AllocationBucket bucket) async {
    final ordered = bucket.copyWith(
      clearId: true,
      archived: false,
      sortOrder: buckets.length,
    );
    final currentSnapshot = {
      for (final b in buckets)
        if (b.id != null) b.id!: b.percentage,
    };
    final newId = await _db.insertBucket(ordered);
    currentSnapshot[newId] = ordered.percentage;
    await _db.savePeriodAllocations(selectedPeriodKey, currentSnapshot);
    await _db.setSetting('active_preset_key', 'kustom');
    _activePresetKey = 'kustom';
    _allBuckets = await _db.getBuckets(includeArchived: true);
    _periodAllocations = await _db.getPeriodAllocations(selectedPeriodKey);
    notifyListeners();
    await WidgetSyncService.refresh();
  }

  Future<void> editBucket(AllocationBucket bucket) async {
    await _db.updateBucketMetadata(bucket);
    final updatedSnapshot = {
      for (final b in buckets)
        if (b.id != null)
          b.id!: b.id == bucket.id ? bucket.percentage : b.percentage,
    };
    if (bucket.id != null) {
      updatedSnapshot[bucket.id!] = bucket.percentage;
    }
    await _db.savePeriodAllocations(selectedPeriodKey, updatedSnapshot);
    await _db.setSetting('active_preset_key', 'kustom');
    _activePresetKey = 'kustom';
    _allBuckets = await _db.getBuckets(includeArchived: true);
    _periodAllocations = await _db.getPeriodAllocations(selectedPeriodKey);
    _recomputePeriodCache();
    notifyListeners();
    await WidgetSyncService.refresh();
  }

  Future<void> removeBucket(int id) async {
    final remaining = {
      for (final b in buckets)
        if (b.id != null && b.id != id) b.id!: b.percentage,
    };
    await _db.archiveBucket(
      id,
      periodKey: selectedPeriodKey,
      remainingPeriodAllocations: remaining,
    );
    await _db.setSetting('active_preset_key', 'kustom');
    await _reloadAll();
    notifyListeners();
    await WidgetSyncService.refresh();
  }

  Future<void> applyPreset(String presetKey) async {
    final priorPeriodKeys = <String>{};
    for (final t in _transactions) {
      final anchor = AppFormatters.periodAnchorForDate(t.date, _periodStartDay);
      final key = AppFormatters.monthKey(anchor);
      if (key.compareTo(selectedPeriodKey) < 0) {
        priorPeriodKeys.add(key);
      }
    }
    for (final key in priorPeriodKeys) {
      await _freezePeriodSnapshotIfMissing(key);
    }

    final en = isEnglish;
    late List<AllocationBucket> preset;
    switch (presetKey) {
      case '50_30_20':
        preset = [
          AllocationBucket(
            name: en ? 'Needs' : 'Kebutuhan Pokok',
            percentage: 50,
            colorValue: const Color(0xFF1C1D1A).toARGB32(),
            iconCodePoint: Icons.shopping_bag_rounded.codePoint,
          ),
          AllocationBucket(
            name: en ? 'Wants & Fun' : 'Keinginan & Hiburan',
            percentage: 30,
            colorValue: const Color(0xFF7B9449).toARGB32(),
            iconCodePoint: Icons.auto_awesome_rounded.codePoint,
          ),
          AllocationBucket(
            name: en ? 'Savings & Investing' : 'Tabungan & Investasi',
            percentage: 20,
            colorValue: const Color(0xFF3E635B).toARGB32(),
            iconCodePoint: Icons.savings_rounded.codePoint,
            isSaving: true,
          ),
        ];
        break;
      default:
        preset = [
          AllocationBucket(
            name: en ? 'Food & Drinks' : 'Makan & Minum',
            percentage: 30,
            colorValue: const Color(0xFF7B9449).toARGB32(),
            iconCodePoint: Icons.restaurant_rounded.codePoint,
          ),
          AllocationBucket(
            name: en ? 'Daily Needs' : 'Kebutuhan Sehari-hari',
            percentage: 25,
            colorValue: const Color(0xFF1C1D1A).toARGB32(),
            iconCodePoint: Icons.shopping_bag_rounded.codePoint,
          ),
          AllocationBucket(
            name: en ? 'Transport' : 'Transportasi',
            percentage: 20,
            colorValue: const Color(0xFF8C6239).toARGB32(),
            iconCodePoint: Icons.directions_car_rounded.codePoint,
          ),
          AllocationBucket(
            name: en ? 'Savings & Emergency' : 'Tabungan & Darurat',
            percentage: 25,
            colorValue: const Color(0xFF3E635B).toARGB32(),
            iconCodePoint: Icons.savings_rounded.codePoint,
            isSaving: true,
          ),
        ];
    }

    await _db.replaceBuckets(preset, periodKey: selectedPeriodKey);
    await _db.setSetting('active_preset_key', presetKey);
    await _reloadAll();
    notifyListeners();
    await WidgetSyncService.refresh();
  }

  /// Replaces the active period's allocation buckets with a user-crafted custom
  /// set ("Pola Kustom"), freezing prior period snapshots first so history stays intact.
  Future<void> applyCustomBuckets(List<AllocationBucket> customBuckets) async {
    if (customBuckets.isEmpty) return;
    final priorPeriodKeys = <String>{};
    for (final t in _transactions) {
      final anchor = AppFormatters.periodAnchorForDate(t.date, _periodStartDay);
      final key = AppFormatters.monthKey(anchor);
      if (key.compareTo(selectedPeriodKey) < 0) {
        priorPeriodKeys.add(key);
      }
    }
    for (final key in priorPeriodKeys) {
      await _freezePeriodSnapshotIfMissing(key);
    }

    await _db.replaceBuckets(customBuckets, periodKey: selectedPeriodKey);
    await _db.setSetting('active_preset_key', 'kustom');
    await _reloadAll();
    notifyListeners();
    await WidgetSyncService.refresh();
  }

  // --- Transactions ---

  Future<int> addTransaction(TransactionItem item) async {
    final normalized = item.copyWith(
      walletId: item.walletId <= 0 ? primaryWalletId : item.walletId,
      amount: item.amount.roundToDouble(),
    );

    // Capture pre-transaction bucket usage ratio for 80% / 100% threshold events
    double? prevRatio;
    if (normalized.type == TransactionType.expense &&
        normalized.bucketId != null &&
        AppFormatters.isDateInPeriod(
          normalized.date,
          _selectedMonth,
          _periodStartDay,
        )) {
      for (final bp in bucketProgressList) {
        if (bp.bucket.id == normalized.bucketId && bp.allocated > 0) {
          prevRatio = bp.spent / bp.allocated;
          break;
        }
      }
    }

    final txPeriodKey = AppFormatters.monthKey(
      AppFormatters.periodAnchorForDate(normalized.date, _periodStartDay),
    );
    await _freezePeriodSnapshotIfMissing(txPeriodKey);

    final id = await _db.insertTransaction(normalized);
    if (normalized.type == TransactionType.expense &&
        normalized.bucketId != null) {
      _lastBucketId = normalized.bucketId;
      await _db.setSetting('last_bucket_id', normalized.bucketId.toString());
    }
    await _reloadAll();
    notifyListeners();

    // Emit reactive event for Thesy & motion feedback
    if (!_eventController.isClosed) {
      if (normalized.type == TransactionType.expense) {
        bool crossed80 = false;
        bool crossed100 = false;
        String? bName;
        int? remPct;
        if (prevRatio != null && normalized.bucketId != null) {
          for (final bp in bucketProgressList) {
            if (bp.bucket.id == normalized.bucketId && bp.allocated > 0) {
              final newRatio = bp.spent / bp.allocated;
              crossed100 = prevRatio < 1.0 && newRatio >= 1.0;
              crossed80 = !crossed100 && prevRatio < 0.8 && newRatio >= 0.8;
              bName = bp.bucket.name;
              remPct = ((1.0 - newRatio) * 100).round().clamp(0, 100);
              break;
            }
          }
        }
        _eventController.add(
          ExpenseAddedEvent(
            amount: normalized.amount,
            crossed80: crossed80,
            crossed100: crossed100,
            bucketName: bName,
            remainingPercent: remPct,
          ),
        );
      } else if (normalized.type == TransactionType.income &&
          !normalized.isOpening) {
        _eventController.add(IncomeAddedEvent(normalized.amount));
      }
    }

    await WidgetSyncService.refresh();
    return id;
  }

  /// Duplicates an existing transaction with today's date (Quick Repeat).
  Future<int> repeatTransactionToday(TransactionItem source) async {
    return addTransaction(
      source.copyWith(
        clearId: true,
        date: defaultDateForSelectedPeriod,
        isOpening: false,
      ),
    );
  }

  Future<void> editTransaction(
    TransactionItem oldItem,
    TransactionItem newItem,
  ) async {
    final normalized = newItem.copyWith(
      walletId: newItem.walletId <= 0 ? primaryWalletId : newItem.walletId,
      amount: newItem.amount.roundToDouble(),
    );
    await _db.updateTransaction(normalized);
    if (normalized.type == TransactionType.expense &&
        normalized.bucketId != null) {
      _lastBucketId = normalized.bucketId;
      await _db.setSetting('last_bucket_id', normalized.bucketId.toString());
    }
    await _reloadAll();
    notifyListeners();
    await WidgetSyncService.refresh();
  }

  /// Optimistically removes [item] (and its entire `group_id` pair if it belongs
  /// to a Pindah Dana group) from memory before DB deletion so Dismissible never
  /// throws "still part of the tree".
  Future<void> removeTransaction(TransactionItem item) async {
    final gid = item.groupId;
    final toRemove = (gid != null && gid.isNotEmpty)
        ? _transactions.where((t) => t.groupId == gid).toList()
        : [item];
    final removeIds = toRemove.map((t) => t.id).toSet();

    _transactions =
        _transactions.where((t) => !removeIds.contains(t.id)).toList();
    if (_wallets.isNotEmpty) {
      final w = _wallets.first;
      double totalDelta = 0;
      for (final rem in toRemove) {
        totalDelta += rem.type == TransactionType.income
            ? -rem.amount
            : rem.type == TransactionType.expense
                ? rem.amount
                : 0.0;
      }
      _wallets = [
        w.copyWith(balance: w.balance + totalDelta),
        ..._wallets.skip(1),
      ];
    }
    _recomputePeriodCache();
    notifyListeners();

    if (item.id != null) {
      await _db.deleteTransaction(item.id!);
    }
    _wallets = await _db.getWallets();
    _transactions = await _db.getTransactions();
    _recomputePeriodCache();
    await _recomputePreviousPeriodRecap();
    notifyListeners();
    await WidgetSyncService.refresh();
  }

  /// Generates a v4-style UUID string locally without external packages.
  String _newGroupId() {
    final rng = Random.secure();
    String hex(int bytes) => List<String>.generate(
          bytes,
          (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
        ).join();
    return '${hex(4)}-${hex(2)}-4${hex(2).substring(1)}-${hex(2)}-${hex(6)}';
  }

  /// Records a **Pindah Dana** transfer + optional **Biaya Admin** fee atomically
  /// inside one DB transaction linked by `group_id`.
  Future<String> recordTransfer({
    required double amount,
    required String fromAccount,
    required String toAccount,
    required double adminFee,
    required DateTime date,
  }) async {
    final groupId = _newGroupId();
    final fromLabel = fromAccount.trim().isEmpty
        ? (isEnglish ? 'Account A' : 'Akun A')
        : fromAccount.trim();
    final toLabel = toAccount.trim().isEmpty
        ? (isEnglish ? 'Account B' : 'Akun B')
        : toAccount.trim();
    final routeTitle = '$fromLabel → $toLabel';

    final txPeriodKey = AppFormatters.monthKey(
      AppFormatters.periodAnchorForDate(date, _periodStartDay),
    );
    await _freezePeriodSnapshotIfMissing(txPeriodKey);

    final transfer = TransactionItem(
      type: TransactionType.transfer,
      amount: amount.roundToDouble(),
      walletId: primaryWalletId,
      toWalletId: primaryWalletId,
      title: routeTitle,
      date: date,
      source: 'manual',
      groupId: groupId,
    );

    TransactionItem? feeExpense;
    if (adminFee > 0) {
      final adminBucketId = await _db.ensureAdminFeeBucket();
      feeExpense = TransactionItem(
        type: TransactionType.expense,
        amount: adminFee.roundToDouble(),
        walletId: primaryWalletId,
        bucketId: adminBucketId,
        title: '${strings.adminFeeBucketName} $routeTitle',
        date: date,
        source: 'manual',
        groupId: groupId,
      );
    }

    await _db.insertTransferGroup(transfer: transfer, feeExpense: feeExpense);
    await _reloadAll();
    notifyListeners();
    await WidgetSyncService.refresh();
    return groupId;
  }

  /// Updates both rows of an existing Pindah Dana `group_id` atomically.
  Future<void> editTransferGroup({
    required String groupId,
    required double amount,
    required String fromAccount,
    required String toAccount,
    required double adminFee,
    required DateTime date,
  }) async {
    final fromLabel = fromAccount.trim().isEmpty
        ? (isEnglish ? 'Account A' : 'Akun A')
        : fromAccount.trim();
    final toLabel = toAccount.trim().isEmpty
        ? (isEnglish ? 'Account B' : 'Akun B')
        : toAccount.trim();
    final routeTitle = '$fromLabel → $toLabel';

    final transfer = TransactionItem(
      type: TransactionType.transfer,
      amount: amount.roundToDouble(),
      walletId: primaryWalletId,
      toWalletId: primaryWalletId,
      title: routeTitle,
      date: date,
      source: 'manual',
      groupId: groupId,
    );

    TransactionItem? feeExpense;
    if (adminFee > 0) {
      final adminBucketId = await _db.ensureAdminFeeBucket();
      feeExpense = TransactionItem(
        type: TransactionType.expense,
        amount: adminFee.roundToDouble(),
        walletId: primaryWalletId,
        bucketId: adminBucketId,
        title: '${strings.adminFeeBucketName} $routeTitle',
        date: date,
        source: 'manual',
        groupId: groupId,
      );
    }

    await _db.updateTransferGroup(
      groupId: groupId,
      transfer: transfer,
      feeExpense: feeExpense,
    );
    await _reloadAll();
    notifyListeners();
    await WidgetSyncService.refresh();
  }

  /// Returns all transactions sharing [groupId].
  List<TransactionItem> transactionsInGroup(String groupId) =>
      _transactions.where((t) => t.groupId == groupId).toList(growable: false);

  /// Top [limit] (default 3) most frequently repeated expenses over the last 30 days,
  /// deduplicated by normalized title (Prompt 04 §1.4).
  List<TransactionItem> frequentExpensesLast30Days({int limit = 3}) {
    final cutoff = _nowProvider().subtract(const Duration(days: 30));
    final counts = <String, int>{};
    final latest = <String, TransactionItem>{};

    for (final t in _transactions) {
      if (t.type != TransactionType.expense) continue;
      if (t.isOpening || t.source == 'adjustment') continue;
      if (t.date.isBefore(cutoff)) continue;
      final b = bucketById(t.bucketId);
      if (b != null && b.isSystem) continue;

      final key = t.title.trim().toLowerCase();
      if (key.isEmpty) continue;
      counts[key] = (counts[key] ?? 0) + 1;
      final prev = latest[key];
      if (prev == null || t.date.isAfter(prev.date)) {
        latest[key] = t;
      }
    }

    final keys = counts.keys.toList()
      ..sort((a, b) {
        final cmp = counts[b]!.compareTo(counts[a]!);
        if (cmp != 0) return cmp;
        return latest[b]!.date.compareTo(latest[a]!.date);
      });

    return keys.take(limit).map((k) => latest[k]!).toList(growable: false);
  }

  /// Up to [limit] (default 4) unique suggested titles matching [bucketId] from history.
  List<String> suggestedTitlesForBucket(int? bucketId, {int limit = 4}) {
    final counts = <String, int>{};
    final display = <String, String>{};
    for (final t in _transactions) {
      if (t.type != TransactionType.expense) continue;
      if (t.isOpening || t.source == 'adjustment') continue;
      if (bucketId != null && t.bucketId != bucketId) continue;
      final b = bucketById(t.bucketId);
      if (b != null && b.isSystem) continue;
      final trimmed = t.title.trim();
      if (trimmed.isEmpty) continue;
      final key = trimmed.toLowerCase();
      counts[key] = (counts[key] ?? 0) + 1;
      display.putIfAbsent(key, () => trimmed);
    }
    final keys = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    return keys.take(limit).map((k) => display[k]!).toList(growable: false);
  }

  /// Recent account labels parsed from prior `"Dari → Ke"` transfer titles.
  List<String> recentTransferAccounts({int limit = 6}) {
    final seen = <String>{};
    final out = <String>[];
    for (final t in _transactions) {
      if (t.type != TransactionType.transfer) continue;
      final parts = t.title.split('→');
      for (final raw in parts) {
        final clean = raw.trim();
        if (clean.isEmpty) continue;
        final key = clean.toLowerCase();
        if (seen.add(key)) {
          out.add(clean);
          if (out.length >= limit) return out;
        }
      }
    }
    return out;
  }

  Future<void> restoreTransaction(TransactionItem item) async {
    await addTransaction(item.copyWith(clearId: true));
  }

  // --- App Preferences (Sarang Thesy, Pengaturan, Dark Mode, Privacy, Guide) ---

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final raw = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
    };
    await _db.setSetting('theme_mode', raw);
  }

  Future<void> toggleDarkMode(Brightness currentBrightness) async {
    final next =
        currentBrightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
    await setThemeMode(next);
  }

  Future<void> setLanguageMode(String mode) async {
    final normalized =
        (mode == 'id' || mode == 'en' || mode == 'system') ? mode : 'system';
    _languageMode = normalized;
    _recomputePeriodCache();
    notifyListeners();
    await _db.setSetting('language_mode', normalized);
    await _recomputePreviousPeriodRecap();
    notifyListeners();
    await WidgetSyncService.refresh();
  }

  /// Called when the Android/iOS device language changes while app is running.
  Future<void> onPlatformLocaleChanged() async {
    if (_languageMode != 'system') return;
    _recomputePeriodCache();
    await _recomputePreviousPeriodRecap();
    notifyListeners();
    await WidgetSyncService.refresh();
  }

  Future<void> setHideAmounts(bool hidden) async {
    _hideAmounts = hidden;
    notifyListeners();
    await _db.setSetting('hide_amounts', hidden ? '1' : '0');
  }

  Future<void> toggleHideAmounts() => setHideAmounts(!_hideAmounts);

  Future<void> setNickname(String value) async {
    _nickname = value.trim();
    await _db.setSetting('nickname', _nickname);
    notifyListeners();
  }

  Future<void> setThesyBubbleEnabled(bool enabled) async {
    _thesyBubbleEnabled = enabled;
    await _db.setSetting('thesy_bubble_enabled', enabled ? '1' : '0');
    notifyListeners();
  }

  Future<void> setThesyMotionMode(String mode) async {
    final normalized =
        (mode == 'reduced' || mode == 'hidden') ? mode : 'normal';
    _thesyMotionMode = normalized;
    await _db.setSetting('thesy_motion_mode', normalized);
    notifyListeners();
  }

  Future<void> incrementNestOpenCount() async {
    _nestOpenCount++;
    await _db.setSetting('nest_open_count', _nestOpenCount.toString());
    notifyListeners();
  }

  Future<void> markGuideCompleted({bool skippedEarly = false}) async {
    final wasUnseen = _guideVersion < currentGuideVersion;
    if (!wasUnseen) return;
    _guideVersion = currentGuideVersion;
    if (skippedEarly) {
      _guideSkippedEarly = true;
    }
    notifyListeners();
    if (skippedEarly) {
      await _db.setSetting('guide_skipped_early', '1');
    }
    await _db.setSetting('guide_version', _guideVersion.toString());
  }

  /// Clears the one-time gentle bubble reminder after Thesy displays it once.
  Future<void> consumeGuideSkippedEarlyHint() async {
    if (!_guideSkippedEarly) return;
    _guideSkippedEarly = false;
    await _db.setSetting('guide_skipped_early', '0');
  }

  // --- Contextual Helpers for Thesy & Sarang Thesy ---

  bool get hasTransactionToday {
    final today = _nowProvider();
    for (final t in _transactions) {
      if (t.isOpening) continue;
      if (t.date.year == today.year &&
          t.date.month == today.month &&
          t.date.day == today.day) {
        return true;
      }
    }
    return false;
  }

  double get savingDisisihkanAmount {
    double sum = 0;
    for (final bp in bucketProgressList) {
      if (bp.bucket.isSaving) {
        sum += bp.spent;
      }
    }
    return sum;
  }

  BucketProgress? get highestNearLimitBucket {
    final candidates = bucketProgressList
        .where((bp) => !bp.bucket.isSaving && bp.allocated > 0 && bp.usageRatio >= 0.8)
        .toList();
    if (candidates.isEmpty) return null;
    candidates.sort((a, b) => b.usageRatio.compareTo(a.usageRatio));
    return candidates.first;
  }

  // --- Balance Adjustment, Offline CSV Export & Full Reset ---

  /// Adjusts actual wallet balance to [actualBalance] by recording a
  /// transparent correction transaction (`source: 'adjustment'`).
  /// Returns the signed delta recorded (0 if already equal).
  Future<double> adjustBalanceTo(double actualBalance) async {
    final diff = actualBalance.roundToDouble() - totalBalance.roundToDouble();
    if (diff == 0) return 0;
    await addTransaction(
      TransactionItem(
        type: diff > 0 ? TransactionType.income : TransactionType.expense,
        amount: diff.abs(),
        walletId: primaryWalletId,
        title: strings.balanceAdjustmentTitle,
        note: strings.balanceAdjustmentNote,
        date: _nowProvider(),
        source: 'adjustment',
      ),
    );
    return diff;
  }

  String _csvEscape(String value) {
    final escaped = value.replaceAll('"', '""');
    if (escaped.contains(',') ||
        escaped.contains('"') ||
        escaped.contains('\n') ||
        escaped.contains('\r')) {
      return '"$escaped"';
    }
    return escaped;
  }

  /// Generates RFC-4180 UTF-8 CSV (with BOM for Excel compatibility) of all
  /// recorded transactions, 100% locally.
  String buildTransactionsCsv() {
    final s = strings;
    final buf = StringBuffer('\uFEFF');
    buf.writeln(
      isEnglish
          ? 'Date,Type,Title,Bucket,Amount,Source,Note'
          : 'Tanggal,Jenis,Judul,Pos,Nominal,Sumber,Catatan',
    );
    for (final t in _transactions) {
      final d =
          '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}-${t.date.day.toString().padLeft(2, '0')} '
          '${t.date.hour.toString().padLeft(2, '0')}:${t.date.minute.toString().padLeft(2, '0')}';
      final jenis = switch (t.type) {
        TransactionType.income => t.isOpening ? s.openingBalance : s.income,
        TransactionType.expense => s.expense,
        TransactionType.transfer => 'Transfer',
      };
      final pos = t.type == TransactionType.expense
          ? (bucketById(t.bucketId)?.name ?? s.noBucket)
          : '-';
      final signedAmount =
          t.type == TransactionType.expense ? -t.amount.round() : t.amount.round();
      final sumber = t.autoSourceName ?? t.source;
      buf.writeln([
        _csvEscape(d),
        _csvEscape(jenis),
        _csvEscape(t.title),
        _csvEscape(pos),
        signedAmount.toString(),
        _csvEscape(sumber),
        _csvEscape(t.note),
      ].join(','));
    }
    return buf.toString();
  }

  Future<void> resetAllData() async {
    await _db.resetAllData();
    _periodStartDay = 1;
    _selectedMonth = AppFormatters.periodAnchorForDate(_nowProvider(), 1);
    _themeMode = ThemeMode.light;
    _languageMode = 'system';
    _hideAmounts = false;
    _nickname = '';
    _thesyBubbleEnabled = true;
    _thesyMotionMode = 'normal';
    _nestOpenCount = 0;
    _guideVersion = 0;
    _onboardingDone = false;
    await _reloadAll();
    notifyListeners();
    await WidgetSyncService.refresh();
  }
}
