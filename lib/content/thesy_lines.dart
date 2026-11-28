import 'dart:math';

import 'package:flutter/material.dart';

import '../config/app_features.dart';
import '../providers/finance_provider.dart';
import '../utils/formatters.dart';

/// All Thesy speech-bubble lines live in one file (ID & EN).
/// Keep EVERY static line crisp (<= 52 chars) so it ALWAYS reads cleanly without ellipsis.
class ThesyLines {
  static const String skippedGuideHint =
      'Panduan tadi dilewati? Cek di sarangku ya.';
  static const String skippedGuideHintEn =
      "Skipped the guide? It's waiting in my nest!";

  static const String nestDiscoveryHint =
      'Psst, geser aku ke kiri buat buka sarangku.';
  static const String nestDiscoveryHintEn =
      'Psst, swipe me left to open my nest!';

  static const List<String> generalAdvice = [
    'Coba Mode Gelap di sarangku—makin estetik!',
    'Di tempat umum? Aktifin Sembunyikan Rp aja.',
    'Mau pos sendiri? Pakai + Kustom di Alokasi.',
    'Pasang widget Thesauros biar catat makin cepat!',
    'Cek jajan harian lewat kalender di Riwayat.',
    'Auto-Catat baca notif bayar 100% offline loh.',
    'Tunggu 24 jam sebelum beli yang bukan butuh.',
    'Kopi Rp 20 rb/hari itu Rp 600 rb sebulan!',
    'Dana darurat idealnya 3–6x pengeluaran bulanan.',
    'Diskon cuma hemat kalau memang kamu perlu.',
    'Cek langganan jarang dipakai, matikan aja.',
    'Sisihkan tabungan di awal, bukan dari sisanya.',
    'Bawa botol minum sendiri hemat banget tiap bulan.',
    'Belanja pakai daftar bikin dompet lebih tenang.',
    'Tekan lama tombol + buat cepat pilih Masuk.',
    'Semua datamu 100% lokal di HP ini. Aman!',
  ];

  static const List<String> generalAdviceEn = [
    'Try Dark Mode in my nest—it looks super sleek!',
    'In public? Turn on Hide Amounts for privacy.',
    'Want your own splits? Use + Custom in Budget.',
    'Add the Thesauros widget for 1-tap logging!',
    'Check daily spending via Calendar in History.',
    'Auto-Log reads payment alerts 100% offline!',
    'Wait 24 hours before buying non-essentials.',
    'Rp 20K coffee daily adds up to Rp 600K/month!',
    'Aim for 3–6 months of expenses in emergencies.',
    'A discount only saves if you truly needed it.',
    'Cancel subscriptions you barely touch anymore.',
    'Pay your savings first, not from leftovers.',
    'Carry your own bottle—easy monthly savings!',
    'Shop with a list to keep impulse buys away.',
    'Long-press the + button to quickly log Income.',
    'All your data stays 100% local on this phone!',
  ];

  static const List<String> annoyedLines = [
    'Eh, geli tau…',
    'Iya iya, aku dengar kok.',
    'Pelan-pelan dong mencetnya…',
    'Lagi jaga peti nih, jangan colek terus.',
  ];

  static const List<String> annoyedLinesEn = [
    'Hey, that tickles…',
    'Okay okay, I hear you!',
    'Easy on the tapping there…',
    "I'm guarding the chest, stop poking!",
  ];

  static const List<String> angryLines = [
    'Udah ah, aku ngambek!',
    'Hmph. Petinya aku jagain sendiri aja.',
    'Cukup! Buluku jadi berantakan!',
    'Sebel ah, aku diam dulu sebentar!',
  ];

  static const List<String> angryLinesEn = [
    "That's it, I'm sulking!",
    "Hmph. I'll guard this chest alone.",
    'Enough! My feathers are ruffled!',
    "I'm giving you the silent treatment!",
  ];

  static String skippedGuide({required bool isEn}) =>
      isEn ? skippedGuideHintEn : skippedGuideHint;

  static String nestDiscovery({required bool isEn}) =>
      isEn ? nestDiscoveryHintEn : nestDiscoveryHint;

  static List<String> advice({required bool isEn}) {
    final all = isEn ? generalAdviceEn : generalAdvice;
    if (kAutoCaptureSupported) return all;
    return all
        .where(
          (line) => !line.contains('Auto-Catat') && !line.contains('Auto-Log'),
        )
        .toList(growable: false);
  }

  static List<String> annoyed({required bool isEn}) =>
      isEn ? annoyedLinesEn : annoyedLines;

  static List<String> angry({required bool isEn}) =>
      isEn ? angryLinesEn : angryLines;

  // --- Spending Map (Peta Pengeluaran) Headlines (Prompt 03 A4) ---

  static String mapHeadlineOverBudget(
    String bucketName,
    int overPercent, {
    required bool isEn,
  }) =>
      isEn
          ? '$bucketName is $overPercent% over budget.'
          : 'Pos $bucketName sudah lewat jatah $overPercent%.';

  static String mapHeadlineSpike(
    String bucketName,
    int risePercent, {
    required bool isEn,
  }) =>
      isEn
          ? '$bucketName is up $risePercent% from last period.'
          : '$bucketName naik $risePercent% dari periode lalu.';

  static String mapHeadlineHabit(
    String label,
    int count,
    String formattedAmount, {
    required bool isEn,
  }) =>
      isEn
          ? '$label already ${count}x this period, total $formattedAmount.'
          : '$label sudah ${count}x periode ini, total $formattedAmount.';

  static String mapHeadlinePeakDay(
    String dateLabel,
    String formattedAmount, {
    required bool isEn,
  }) =>
      isEn
          ? '$dateLabel was your highest spend day: $formattedAmount.'
          : '$dateLabel jadi hari paling boros: $formattedAmount.';

  static String mapHeadlineOnTrack({required bool isEn}) => isEn
      ? 'Your spending this period is still on plan.'
      : 'Pengeluaranmu periode ini masih sesuai rencana.';
}

/// Mixes all currently relevant contextual tips with fresh items from a
/// non-repeating shuffle bag of general tips, guaranteeing every deliberate
/// tap always returns a line different from the previous one.
class AdviceBag {
  final Random _rng;
  final List<String> _bag = [];
  bool? _bagIsEn;
  bool _shownNestHint = false;
  String? _last;

  AdviceBag({Random? random}) : _rng = random ?? Random();

  String next(FinanceProvider p) {
    final isEn = p.isEnglish;
    if (_bagIsEn != null && _bagIsEn != isEn) {
      _bag.clear();
    }
    _bagIsEn = isEn;

    // 0. One-time gentle reminder if user skipped initial guide before step 3
    if (p.guideSkippedEarly) {
      p.consumeGuideSkippedEarlyHint();
      return _last = ThesyLines.skippedGuide(isEn: isEn);
    }

    // 1. High-priority discovery hint once per session while Sarang never opened
    if (p.nestOpenCount == 0 && !_shownNestHint) {
      _shownNestHint = true;
      return _last = ThesyLines.nestDiscovery(isEn: isEn);
    }

    // 2. Build dynamic pool of ALL matching contextual lines + 2 fresh general tips
    final pool = <String>[];

    if (p.totalBalance < 0) {
      pool.add(
        isEn
            ? 'Negative balance. Check your top spend first.'
            : 'Saldo minus. Cek pos paling boros dulu, yuk.',
      );
    }
    if (p.unrecordedCapitalGap > 0) {
      pool.add(
        isEn
            ? 'Log budget to balance for accurate daily limits.'
            : 'Catat modal ke saldo biar jatah harian akurat.',
      );
    }
    if (p.safeDailySpend > 0 && !p.hideAmounts) {
      final safe = AppFormatters.compactRupiah(p.safeDailySpend, isEn: isEn);
      pool.add(
        isEn
            ? 'Safe to spend $safe today. Savings are safe!'
            : 'Aman jajan $safe hari ini. Tabungan aman!',
      );
    }

    final nearLimit = p.highestNearLimitBucket;
    if (nearLimit != null) {
      if (nearLimit.isDepleted) {
        pool.add(
          isEn
              ? '${nearLimit.bucket.name} is empty. Slow down!'
              : 'Pos ${nearLimit.bucket.name} sudah habis. Rem dulu ya!',
        );
      } else {
        final remPct =
            ((1.0 - nearLimit.usageRatio) * 100).round().clamp(1, 20);
        pool.add(
          isEn
              ? '${nearLimit.bucket.name} has $remPct% left. Easy!'
              : 'Pos ${nearLimit.bucket.name} tinggal $remPct%. Hemat dulu yuk.',
        );
      }
    }

    final uncatCount = p.uncategorizedPeriodExpenses.length;
    if (uncatCount > 0) {
      pool.add(
        isEn
            ? '$uncatCount ${uncatCount == 1 ? 'coin needs' : 'coins need'} a budget bucket.'
            : 'Ada $uncatCount koin belum masuk pos mana pun.',
      );
    }

    if (p.hasSavingBucket &&
        p.effectiveCapital > 0 &&
        p.savingDisisihkanAmount <= 0) {
      pool.add(
        isEn
            ? "Set aside savings first. I'll guard the chest!"
            : 'Sisihkan tabungan duluan. Aku jagain petinya!',
      );
    }

    if (!p.hasTransactionToday && p.now.hour >= 19) {
      pool.add(
        isEn
            ? 'No logs today yet. Did you have a no-spend day?'
            : 'Belum ada catatan hari ini. Nggak jajan nih?',
      );
    }

    if (p.selectedPeriodKey == p.currentPeriodKey &&
        p.remainingDaysInPeriod > 0 &&
        p.remainingDaysInPeriod <= 2) {
      final days = p.remainingDaysInPeriod;
      if (isEn) {
        pool.add(
          days == 1
              ? 'Payday tomorrow! Hold off that checkout.'
              : '$days days to payday. Hold off that checkout!',
        );
      } else {
        pool.add(
          days == 1
              ? 'Besok gajian! Tahan dulu checkout-nya.'
              : '$days hari lagi gajian. Tahan checkout-nya!',
        );
      }
    }

    if (p.themeMode != ThemeMode.dark) {
      pool.add(
        isEn
            ? 'Try Dark Mode in my nest—even prettier!'
            : 'Coba Mode Gelap di sarangku—lebih cantik!',
      );
    }

    pool.addAll(_drawGeneral(2, isEn: isEn));
    pool.removeWhere((line) => line == _last);

    if (pool.isEmpty) {
      pool.addAll(_drawGeneral(1, isEn: isEn));
    }

    final picked = pool[_rng.nextInt(pool.length)];
    _last = picked;
    return picked;
  }

  Iterable<String> _drawGeneral(int n, {required bool isEn}) sync* {
    for (var i = 0; i < n; i++) {
      if (_bag.isEmpty) {
        _bag.addAll(ThesyLines.advice(isEn: isEn));
        _bag.shuffle(_rng);
      }
      yield _bag.removeLast();
    }
  }
}
