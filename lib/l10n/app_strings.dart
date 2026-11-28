import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../providers/finance_provider.dart';

/// Strongly typed, zero-dependency bilingual copy (Indonesian & English).
/// Resolved live via [FinanceProvider.languageMode] (`'system'` | `'id'` | `'en'`).
class AppStrings {
  final bool isEn;

  const AppStrings(this.isEn);

  // --- Common ---
  String get cancel => isEn ? 'Cancel' : 'Batal';
  String get save => isEn ? 'Save' : 'Simpan';
  String get close => isEn ? 'Close' : 'Tutup';
  String get skip => isEn ? 'Skip' : 'Lewati';
  String get next => isEn ? 'Next' : 'Lanjut';
  String get done => isEn ? 'Done' : 'Selesai';
  String get delete => isEn ? 'Delete' : 'Hapus';
  String get undo => isEn ? 'Undo' : 'Batalkan';
  String get retry => isEn ? 'Try Again' : 'Coba Lagi';
  String get savingsBadge => isEn ? 'Savings' : 'Tabungan';
  String get noBucket => isEn ? 'No Bucket' : 'Tanpa Pos';
  String get archivedBucket => isEn ? 'Archived Bucket' : 'Pos Terarsip';
  String get openingBalance => isEn ? 'Opening Balance' : 'Saldo Awal';
  String get income => isEn ? 'Income' : 'Pemasukan';
  String get expense => isEn ? 'Expense' : 'Pengeluaran';
  String get balanceAdjustmentTitle =>
      isEn ? 'Balance Adjustment' : 'Koreksi Saldo';
  String get balanceAdjustmentNote =>
      isEn ? 'Actual balance adjustment' : 'Penyesuaian saldo aktual';

  // --- Dock & HomeShell ---
  String get tabHome => isEn ? 'Home' : 'Beranda';
  String get tabMap => isEn ? 'Map' : 'Peta';
  String get tabAllocation => isEn ? 'Budget' : 'Alokasi';
  String get tabHistory => isEn ? 'History' : 'Riwayat';
  String get transfer => isEn ? 'Transfer' : 'Pindah';
  String get transferFunds => isEn ? 'Move Funds' : 'Pindah Dana';
  String get comingSoon => isEn ? 'Coming Soon' : 'Segera';
  String get loadingApp => isEn ? 'Loading Thesauros...' : 'Memuat Thesauros...';
  String get chestOpenFailed =>
      isEn ? 'Failed to open chest' : 'Peti gagal dibuka';
  String get chooseTxType =>
      isEn ? 'Choose Transaction Type' : 'Pilih Jenis Transaksi';
  String get fabSemantics => isEn
      ? 'Add new transaction (long press to choose type)'
      : 'Catat transaksi baru (tekan lama untuk pilih jenis)';
  String bucketReached100(String name) => isEn
      ? '$name bucket has reached 100%!'
      : 'Pos $name sudah mencapai 100%!';
  String bucketRemainingPct(String name, int pct) =>
      isEn ? '$name has $pct% left' : '$name tinggal $pct%';

  // --- Dashboard (Beranda) ---
  String get nestMenuSemantics =>
      isEn ? "Thesy's Nest menu" : 'Menu Sarang Thesy';
  String get whereMoneyWent =>
      isEn ? 'Where your money goes' : 'Ke mana uangmu pergi';
  String get openMapArrow => isEn ? 'Open Map →' : 'Buka Peta →';
  String get openMapSemantics =>
      isEn ? 'Open Spending Map' : 'Buka Peta Pengeluaran';
  String get needsSortSticker => isEn ? 'NEEDS BUCKET' : 'PERLU DIATUR';
  String get moveToMyAccount =>
      isEn ? 'Move to my account' : 'Pindah ke akunku';
  String movedToTransferSnack(String title) => isEn
      ? '"$title" marked as self-transfer (balance restored)'
      : '"$title" dipindah sebagai transfer ke akunku (saldo dikembalikan)';
  String heroSemantics(String balance, String income, String expense) => isEn
      ? 'Current balance $balance, income $income, expense $expense'
      : 'Saldo saat ini $balance, pemasukan $income, pengeluaran $expense';
  String get allocationTitle => isEn ? 'Budget Allocation' : 'Alokasi Modal';
  String get manageArrow => isEn ? 'Manage →' : 'Atur →';
  String get manageAllocationSemantics =>
      isEn ? 'Manage budget allocation' : 'Atur alokasi modal';
  String get capitalUnsetPrompt => isEn
      ? 'Period budget is not set yet. Log income or set a manual budget.'
      : 'Modal periode belum diatur. Catat pemasukan atau atur modal manual.';
  String get recentTransactions =>
      isEn ? 'Recent Transactions' : 'Transaksi Terbaru';
  String get seeAllArrow => isEn ? 'All →' : 'Semua →';
  String get seeAllTxSemantics =>
      isEn ? 'View all transactions' : 'Lihat semua transaksi';
  String get noTxThisPeriod => isEn
      ? 'No transactions this period yet'
      : 'Belum ada transaksi periode ini';
  String get tapPlusHint => isEn
      ? 'Tap the + button below to log an expense or income.'
      : 'Tap tombol + di bawah untuk mencatat pengeluaran atau pemasukan.';
  String get currentBalance => isEn ? 'Current Balance' : 'Saldo Saat Ini';
  String get moodNegative => isEn ? '✦ Negative Balance' : '✦ Saldo Negatif';
  String get moodOverBudget => isEn ? '✦ Over Budget' : '✦ Ada Pos Jebol';
  String get moodRunningLow => isEn ? '✦ Running Low' : '✦ Ada Pos Menipis';
  String get moodEmpty => isEn ? '✦ Ready to Start' : '✦ Siap Mulai';
  String get moodSafe => isEn ? '✦ Safe & Guarded' : '✦ Peti Aman & Terjaga';
  String get recordUnrecordedSemantics => isEn
      ? 'Log unrecorded budget into balance'
      : 'Catat modal yang belum masuk ke saldo';
  String unrecordedGapText(String compact) => isEn
      ? 'Budget $compact not yet logged in balance'
      : 'Modal $compact belum tercatat di saldo';
  String get recordArrow => isEn ? 'Log →' : 'Catat →';
  String openingRecordedSnack(String rupiah) => isEn
      ? 'Opening Balance $rupiah logged!'
      : 'Saldo Awal $rupiah berhasil dicatat!';
  String get safeDailySemantics => isEn
      ? 'Safe daily spending summary'
      : 'Ringkasan aman dibelanjakan hari ini';
  String get safeDailyTitle =>
      isEn ? 'Safe to spend today' : 'Aman dibelanjakan hari ini';
  String pastPeriodRemainingTitle(String label) =>
      isEn ? 'Remaining budget for $label' : 'Sisa modal periode $label';
  String get perDay => isEn ? '/ day' : '/ hari';
  String safeDailyPastSub(String spent, String cap) =>
      isEn ? 'Spent $spent of $cap' : 'Total keluar $spent dari $cap';
  String safeDailyNoFundsSub(String bal) => isEn
      ? 'Current balance $bal · Log opening balance above first'
      : 'Saldo saat ini $bal · Catat saldo awal di kartu atas dulu';
  String safeDailyOverCapSub(String over) => isEn
      ? 'Spending exceeds budget by $over'
      : 'Pengeluaran melebihi modal $over';
  String safeDailyNormalSub(String rem, int days, bool hasSaving) {
    if (isEn) {
      final dayWord = days == 1 ? 'day' : 'days';
      final savingNote = hasSaving ? ' · Savings safe' : '';
      return 'Spendable $rem · $days $dayWord left$savingNote';
    }
    final savingNote = hasSaving ? ' · Tabungan aman' : '';
    return 'Sisa belanja $rem · $days hari lagi$savingNote';
  }

  String get emptyChestTitle =>
      isEn ? 'Your chest is empty' : 'Peti masih kosong';
  String get emptyChestBody => isEn
      ? 'Log your first income so your daily safe spend and budget buckets calculate automatically.'
      : 'Catat pemasukan pertamamu supaya jatah harian dan pos alokasi langsung terhitung otomatis.';
  String get logFirstIncome =>
      isEn ? 'Log First Income' : 'Catat Pemasukan Pertama';
  String get orSetManualCapital => isEn
      ? 'Or set manual budget & payday →'
      : 'Atau atur modal manual & tgl gajian →';
  String uncatCountLabel(int count) => isEn
      ? '$count uncategorized ${count == 1 ? 'expense' : 'expenses'}'
      : '$count pengeluaran belum dialokasikan';
  String get deleteUncatSemantics => isEn
      ? 'Delete uncategorized transaction'
      : 'Hapus transaksi belum dialokasikan';
  String autoFromDate(String src, String date) =>
      isEn ? 'Auto from $src · $date' : 'Auto dari $src · $date';
  String noBucketDate(String date) =>
      isEn ? 'No Bucket · $date' : 'Tanpa Pos · $date';
  String similarDupHint(String title, int mins) => isEn
      ? 'Similar to "$title" ($mins min ago)'
      : 'Mirip "$title" ($mins mnt lalu)';
  String get deleteDuplicate => isEn ? 'Delete duplicate' : 'Hapus duplikat';
  String get deleteDuplicateSemantics => isEn
      ? 'Delete possible duplicate transaction'
      : 'Hapus kemungkinan transaksi duplikat';
  String get tapBucketToAssign => isEn
      ? 'Tap a bucket to assign:'
      : 'Tap pos untuk langsung alokasikan:';
  String assignToBucketSemantics(String title, String bucket) =>
      isEn ? 'Assign $title to $bucket' : 'Alokasikan $title ke $bucket';
  String assignedToBucketSnack(String title, String bucket) =>
      isEn ? '"$title" assigned to $bucket' : '"$title" masuk ke pos $bucket';
  String deletedSnack(String title) =>
      isEn ? '"$title" deleted' : '"$title" dihapus';
  String duplicateDeletedSnack(String title) =>
      isEn ? 'Duplicate "$title" deleted' : 'Duplikat "$title" dihapus';
  String recapTitle(String label) => isEn ? 'Recap $label' : 'Rekap $label';
  String recapSaved(String amt, int pct) => isEn
      ? 'Saved $amt${pct > 0 ? ' ($pct%)' : ''}'
      : 'Berhasil simpan $amt${pct > 0 ? ' ($pct%)' : ''}';
  String recapDeficit(String amt) =>
      isEn ? 'Over budget by $amt' : 'Lebih $amt dari modal';
  String get recapExact => isEn
      ? 'Spending matched your budget'
      : 'Pengeluaran pas dengan modal';
  String recapSub(bool usedManual, String base, String expense) => isEn
      ? '${usedManual ? 'Budget' : 'Income'} $base · Spent $expense'
      : '${usedManual ? 'Modal' : 'Masuk'} $base · Keluar $expense';
  String viewPeriodArrow(String label) =>
      isEn ? 'View $label →' : 'Lihat $label →';
  String get dismissRecapSemantics =>
      isEn ? 'Dismiss previous period recap' : 'Tutup rekap bulan kemarin';
  String get viewPrevPeriodSemantics =>
      isEn ? 'View previous period details' : 'Lihat detail periode kemarin';
  String savingSetAsideProgress(String spent, String alloc) =>
      isEn ? 'Set aside $spent / $alloc' : 'Disisihkan $spent / $alloc';
  String overByAmount(String amt) => isEn ? 'Over $amt' : 'Lebih $amt';
  String get depleted100 => isEn ? 'Used up (100%)' : 'Habis (100%)';
  String leftAmount(String amt) => isEn ? '$amt left' : 'Sisa $amt';

  // --- Allocation (Alokasi) ---
  String get newBucketBtn => isEn ? '+ New Bucket' : '+ Pos Baru';
  String get addBucketSemantics =>
      isEn ? 'Add new budget bucket' : 'Tambah pos alokasi baru';
  String get setCapitalBtn => isEn ? 'Set Budget' : 'Atur Modal';
  String get setCapitalSemantics =>
      isEn ? 'Set budget and payday' : 'Atur modal dan tanggal gajian';
  String get periodCapitalLabel => isEn ? 'Period Budget' : 'Modal Periode Ini';
  String capitalSourceDesc(bool useActual, int day) {
    if (isEn) {
      final mode = useActual
          ? "Automatic from this period's income"
          : 'Manual budget (carries over each period)';
      return '$mode · Starts day $day';
    }
    final mode = useActual
        ? 'Otomatis dari pemasukan periode ini'
        : 'Modal manual (otomatis berlanjut tiap periode)';
    return '$mode · Mulai tgl $day';
  }

  String get allocStatusExact =>
      isEn ? '✓ 100% allocated' : '✓ Pas 100% teralokasi';
  String allocStatusLeft(String pct) =>
      isEn ? '$pct unallocated' : 'Sisa $pct belum dialokasikan';
  String allocStatusOver(String pct) =>
      isEn ? 'Exceeds 100% (+$pct)' : 'Melebihi 100% (+$pct)';
  String get presetStandard => isEn ? 'Standard (4)' : 'Standar (4 Pos)';
  String get presetCustomActive => isEn ? 'Custom ✎' : 'Kustom ✎';
  String get presetCustomAdd => isEn ? '+ Custom' : '+ Kustom';
  String applyPresetTitle(String label) =>
      isEn ? 'Use $label preset?' : 'Pakai pola $label?';
  String get applyPresetBody => isEn
      ? 'Active buckets for this period will be replaced by the new preset. Old buckets are archived safely and all past transactions stay intact.'
      : 'Pos alokasi aktif untuk periode ini akan diganti dengan pola baru. Pos lama diarsipkan secara aman dan seluruh riwayat transaksimu tetap utuh.';
  String get yesApply => isEn ? 'Yes, Apply' : 'Ya, Terapkan';
  String get unallocatedLabel => isEn ? 'Unallocated' : 'Belum dialokasikan';
  String targetAmount(String amt) => 'Target $amt';
  String budgetAmount(String amt) => isEn ? 'Budget $amt' : 'Jatah $amt';
  String setAsideAmount(String amt) =>
      isEn ? 'Set aside $amt' : 'Disisihkan $amt';
  String usedAmount(String amt) => isEn ? 'Spent $amt' : 'Terpakai $amt';
  String ofAmount(String amt) => isEn ? 'of $amt' : 'dari $amt';
  String editBucketSemantics(String name) =>
      isEn ? 'Edit $name bucket' : 'Edit pos $name';

  // --- Capital & Period Dialog ---
  String get capitalDialogTitle =>
      isEn ? 'Budget & Payday Cycle' : 'Modal & Siklus Periode';
  String get autoFromIncomeTitle =>
      isEn ? 'Automatic from Income' : 'Otomatis dari Pemasukan';
  String periodIncomeSub(String amt) =>
      isEn ? 'Income this period: $amt' : 'Pemasukan periode ini: $amt';
  String get manualCapitalLabel =>
      isEn ? 'Manual Budget Amount (Rp)' : 'Nominal Modal Manual (Rp)';
  String get paydayTitle =>
      isEn ? 'Period Start Day (Payday)' : 'Tanggal Mulai Periode (Gajian)';
  String get paydayCalendarDesc => isEn
      ? 'Follows calendar month (1st – end of month).'
      : 'Mengikuti bulan kalender (1 – akhir bulan).';
  String paydayCustomDesc(int day) => isEn
      ? 'Period runs from day $day – day ${day - 1} next month.'
      : 'Periode berjalan tiap tgl $day – tgl ${day - 1} bulan berikutnya.';
  String dayChip(int day) => isEn ? 'Day $day' : 'Tgl $day';
  String get orPickDay =>
      isEn ? 'Or pick a day (1–28):' : 'Atau pilih tanggal (1–28):';
  String get recapNotifDialogTitle =>
      isEn ? 'Start-of-Period Recap Alert' : 'Notif Rekap Awal Periode';
  String recapNotifDialogSub(int day) => isEn
      ? 'Local alert on day $day at 09:00 summarizing how much you saved last period.'
      : 'Notif lokal tiap tgl $day jam 09:00 tentang berapa yang berhasil disimpan periode kemarin.';
  String get testRecapNow =>
      isEn ? 'Send Test Recap Now' : 'Tes Notif Rekap Sekarang';
  String get testRecapSent => isEn
      ? 'Preview recap notification sent!'
      : 'Notifikasi pratinjau rekap dikirim!';
  String get testRecapPermNeeded => isEn
      ? 'Allow Thesauros notifications in the Android prompt.'
      : 'Izinkan notifikasi Thesauros di pop-up Android.';

  // --- Auto-Capture Settings Sheet ---
  String get autoCapSemantics => isEn
      ? 'Auto-Log Notification settings'
      : 'Pengaturan Auto-Catat Notifikasi';
  String get autoCapTitle => isEn
      ? 'Auto-Log Notifications (100% Local)'
      : 'Auto-Catat Notifikasi (100% Lokal)';
  String get autoCapBody => isEn
      ? 'Reads successful payment alerts from Indonesian banks & e-wallets right on your phone with zero internet. Expenses land in "Uncategorized" for 1-tap bucket assignment on Home or Widget.'
      : 'Membaca notifikasi pembayaran berhasil dari bank & e-wallet Indonesia langsung di HP-mu tanpa internet. Pengeluaran tercatat sebagai "Belum dialokasikan" agar bisa kamu tap 1x ke pos di Beranda atau Widget.';
  String get checkingPerm =>
      isEn ? 'Checking permission...' : 'Memeriksa izin...';
  String get notifAccessActive => isEn
      ? 'Android Notification Access Active ✓'
      : 'Akses Notifikasi Android Aktif ✓';
  String get notifAccessInactive => isEn
      ? 'Notification Access Not Enabled'
      : 'Akses Notifikasi Belum Aktif';
  String get notifAccessActiveSub => isEn
      ? 'Thesauros is ready to capture local payment alerts.'
      : 'Thesauros siap menangkap notif pembayaran lokal.';
  String get notifAccessInactiveSub => isEn
      ? 'Allow "Thesauros Auto-Catat" in Android settings.'
      : 'Izinkan "Thesauros Auto-Catat" di pengaturan Android.';
  String get settingsBtn => isEn ? 'Settings' : 'Pengaturan';
  String get allowBtn => isEn ? 'Allow' : 'Izinkan';
  String get restrictedTitle => isEn
      ? 'Toggle greyed out on Android 13–15 (sideloaded APK)?'
      : 'Toggle abu-abu di Android 13–15 (APK sideload)?';
  String get restrictedSteps => isEn
      ? '1. Tap "Open App Info" below\n'
          '2. Tap the three-dot menu (⋮) in the top-right corner\n'
          '3. Choose "Allow restricted settings", then return and enable Notification Access.'
      : '1. Tap "Buka Info Aplikasi" di bawah\n'
          '2. Ketuk menu titik tiga (⋮) di pojok kanan atas\n'
          '3. Pilih "Izinkan pengaturan terbatas", lalu kembali dan nyalakan Akses Notifikasi.';
  String get openAppInfoBtn =>
      isEn ? 'Open App Info →' : 'Buka Info Aplikasi →';
  String get enableAutoCapTitle =>
      isEn ? 'Enable Payment Auto-Log' : 'Aktifkan Auto-Catat Pembayaran';
  String get enableAutoCapSub => isEn
      ? 'OTPs, promos, failed payments, e-wallet top-ups & incoming transfers are ignored automatically.'
      : 'OTP, promo, gagal, top-up e-wallet & uang masuk otomatis diabaikan.';
  String get testParserTitle => isEn
      ? 'Test Notification Parser (Safe, Does Not Change Balance)'
      : 'Uji Parser Notifikasi (Aman, Tidak Mengubah Saldo)';
  String get testParserHint => isEn
      ? 'Paste sample bank/e-wallet notification text...'
      : 'Tempel contoh teks notifikasi bank/e-wallet...';
  String get testParserSemantics => isEn
      ? 'Test notification parsing without changing balance'
      : 'Uji hasil baca notifikasi tanpa mengubah saldo';
  String get testingBtn => isEn ? 'Testing...' : 'Menguji...';
  String get testNotifBtn =>
      isEn ? 'Test Notification Text' : 'Uji Teks Notifikasi';
  String testMatched(String title, String amt) => isEn
      ? '✓ Detected: $title · $amt (not saved to balance)'
      : '✓ Terdeteksi: $title · $amt (tidak disimpan ke saldo)';
  String testIgnored(String reason) =>
      isEn ? 'Ignored: $reason' : 'Diabaikan: $reason';

  // --- Custom Preset Builder ---
  String get customPresetTitle =>
      isEn ? 'Custom Budget Preset' : 'Pola Alokasi Kustom';
  String get customPresetSub => isEn
      ? 'Design your own buckets & percentages.'
      : 'Susun daftar pos & persentase versimu sendiri.';
  String get exact100Short => isEn ? '✓ Exact 100%' : '✓ Pas 100%';
  String overPctShort(String pct) => isEn ? 'Over +$pct' : 'Lebih +$pct';
  String leftPctShort(String pct) => isEn ? '$pct left' : 'Sisa $pct';
  String get addBucketShort => isEn ? '+ Add Bucket' : '+ Tambah Pos';
  String get addCustomRowSemantics =>
      isEn ? 'Add new custom bucket row' : 'Tambah baris pos kustom baru';
  String get splitEvenly100 => isEn ? 'Split Evenly 100%' : 'Bagi Rata 100%';
  String get startFrom2Buckets =>
      isEn ? 'Start with 2 Buckets' : 'Mulai dari 2 Pos';
  String get addOwnBucket =>
      isEn ? 'Add Custom Bucket' : 'Tambah Pos Sendiri';
  String get bucketNameLabel => isEn ? 'Bucket Name' : 'Nama Pos';
  String get bucketNameHint =>
      isEn ? 'e.g. Hobbies / Parents' : 'Mis. Hobi / Orang Tua';
  String get removeRowTooltip =>
      isEn ? 'Remove bucket row' : 'Hapus baris pos';
  String get savingBtn => isEn ? 'Saving...' : 'Menyimpan...';
  String applyCustomPresetBtn(String pct) =>
      isEn ? 'Apply Custom Preset ($pct)' : 'Terapkan Pola Kustom ($pct)';
  String customPresetAppliedSnack(int n) => isEn
      ? 'Custom preset ($n buckets) applied!'
      : 'Pola kustom ($n pos) diterapkan!';
  String get defaultBlankNeeds => isEn ? 'Needs' : 'Kebutuhan';
  String get defaultBlankSavings => isEn ? 'Savings' : 'Tabungan';

  // --- Bucket Form Dialog ---
  String get editBucketTitle =>
      isEn ? 'Edit Budget Bucket' : 'Edit Pos Alokasi';
  String get addBucketTitle =>
      isEn ? 'Add Budget Bucket' : 'Tambah Pos Alokasi';
  String get bucketFormNameLabel =>
      isEn ? 'Bucket / Category Name' : 'Nama Pos / Kebutuhan';
  String get bucketFormNameHint => isEn
      ? 'e.g. Food, Investing, Bills'
      : 'Misal: Makan, Investasi, Cicilan';
  String get requiredField => isEn ? 'Required' : 'Wajib diisi';
  String get capitalPctLabel =>
      isEn ? 'Budget Percentage' : 'Persentase Modal';
  String maxAvailableDesc(String pct, String period) => isEn
      ? 'Max available: $pct (applies from $period onward)'
      : 'Maksimal tersedia: $pct (hanya berlaku untuk periode $period ke depan)';
  String get allocFullWarning => isEn
      ? 'Total allocation is already 100%. Reduce another bucket first to free up room here.'
      : 'Total alokasi sudah 100%. Kurangi persentase pos lain terlebih dahulu untuk menambah jatah pos ini.';
  String estimatedAlloc(String amt) =>
      isEn ? 'Estimated budget: $amt' : 'Estimasi jatah: $amt';
  String get barColorTone => isEn ? 'Bar Color Tone' : 'Tone Warna Bar';
  String get iconLabel => isEn ? 'Icon' : 'Ikon';
  String get savingBucketSwitchTitle =>
      isEn ? 'Savings / Investment Bucket' : 'Pos Tabungan / Investasi';
  String get savingBucketSwitchSub => isEn
      ? 'Excluded from daily safe-to-spend calculation'
      : 'Dikecualikan dari hitungan aman dibelanjakan hari ini';
  String archiveBucketTitle(String name) =>
      isEn ? 'Archive "$name"?' : 'Arsipkan "$name"?';
  String get archiveBucketBody => isEn
      ? 'This bucket will be hidden from active buckets for this period. Past transactions stay safe and keep this bucket name.'
      : 'Pos ini akan disembunyikan dari daftar aktif periode ini. Semua riwayat transaksi lama tetap aman dan mempertahankan nama pos ini.';
  String get archiveBtn => isEn ? 'Archive' : 'Arsipkan';

  // --- Transactions (Riwayat) & Calendar & MonthPill ---
  String get filterAll => isEn ? 'All' : 'Semua';
  String get filterExpense => isEn ? 'Expense' : 'Keluar';
  String get filterIncome => isEn ? 'Income' : 'Masuk';
  String get listViewTooltip => isEn ? 'List view' : 'Tampilan daftar';
  String get calendarViewTooltip =>
      isEn ? 'Daily calendar view' : 'Tampilan kalender harian';
  String spentAmt(String amt) => isEn ? 'Spent $amt' : 'Keluar $amt';
  String txCount(int n) => isEn
      ? '$n ${n == 1 ? 'transaction' : 'transactions'}'
      : '$n transaksi';
  String get addQuickBtn => isEn ? '+ Add' : '+ Catat';
  String get spendByBucket =>
      isEn ? 'Spending by Bucket' : 'Pengeluaran per Pos';
  String noTxOnDate(String date) => isEn
      ? 'No transactions on $date'
      : 'Tidak ada transaksi di $date';
  String get chestReadyHint => isEn
      ? 'Your chest is ready to log income and expenses.'
      : 'Peti hartamu siap mencatat pemasukan dan pengeluaran.';
  String get repeatTxTitle => isEn ? 'Log again today?' : 'Catat lagi hari ini?';
  String repeatTxBody(String title, String amt, String date) => isEn
      ? 'Duplicate "$title" ($amt) for $date.'
      : 'Duplikat "$title" ($amt) untuk tanggal $date.';
  String get repeatTxBtn => isEn ? 'Log Again' : 'Catat Lagi';
  String repeatTxSnack(String title) =>
      isEn ? '"$title" logged again!' : '"$title" dicatat lagi!';
  String editTxSemantics(String title) => isEn
      ? 'Edit transaction $title (long press to log again)'
      : 'Edit transaksi $title (tekan lama untuk catat lagi)';
  String get birdNoteTitle => isEn ? "Thesy's Note" : 'Catatan Si Burung';
  String birdNoteBody(String name, int pct) => isEn
      ? 'Your biggest spending this period is in $name ($pct%).'
      : 'Pengeluaran terbesarmu periode ini ada di pos $name ($pct%).';
  String get thisPeriod => isEn ? 'This Period' : 'Periode Ini';
  String get prevPeriodTooltip =>
      isEn ? 'Previous period' : 'Periode sebelumnya';
  String get nextPeriodTooltip => isEn ? 'Next period' : 'Periode berikutnya';
  String pickPeriodSemantics(String label) => isEn
      ? 'Pick month and year, currently $label'
      : 'Pilih bulan dan tahun, saat ini $label';
  String get prevYearTooltip => isEn ? 'Previous year' : 'Tahun sebelumnya';
  String get nextYearTooltip => isEn ? 'Next year' : 'Tahun berikutnya';
  String activeCycleStart(int day) => isEn
      ? 'Active cycle: starts on day $day each month'
      : 'Siklus aktif: mulai tgl $day tiap bulan';
  List<String> get weekdays => isEn
      ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
      : const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  // --- AddTransactionSheet ---
  String get logExpense => isEn ? 'Log Expense' : 'Catat Pengeluaran';
  String get logIncome => isEn ? 'Log Income' : 'Catat Pemasukan';
  String get logExpenseSub => isEn
      ? 'Tracked spending keeps your buckets safe'
      : 'Koin terbang terpantau, jatah pos tetap aman';
  String get logIncomeSub => isEn
      ? 'Your current balance increases automatically'
      : 'Saldo saat ini otomatis bertambah';
  String get expenseAmountLabel =>
      isEn ? 'Expense Amount' : 'Nominal Pengeluaran';
  String get incomeAmountLabel =>
      isEn ? 'Income Amount' : 'Nominal Pemasukan';
  String get amountMustBePositive => isEn
      ? 'Enter an amount greater than 0'
      : 'Masukkan nominal lebih dari 0';
  String get noteFieldLabel => isEn ? 'Description' : 'Keterangan';
  String get expenseTitleHint =>
      isEn ? 'e.g. Lunch & Coffee' : 'Misal: Makan Siang & Kopi';
  String get incomeTitleHint =>
      isEn ? 'e.g. Monthly Salary, Bonus' : 'Misal: Gaji Bulanan, Bonus';
  String get pickBucketLabel =>
      isEn ? 'Choose Budget Bucket' : 'Pilih Pos Alokasi';
  String get dateLabel => isEn ? 'Date' : 'Tanggal';
  String get pickDateSemantics =>
      isEn ? 'Pick transaction date' : 'Pilih tanggal transaksi';
  String get savedCheck => isEn ? '✓ Saved' : '✓ Tersimpan';
  String get saveChanges => isEn ? 'Save Changes' : 'Simpan Perubahan';
  String get saveExpense => isEn ? 'Save Expense' : 'Simpan Pengeluaran';
  String get saveIncome => isEn ? 'Save Income' : 'Simpan Pemasukan';
  String saveTxFailed(Object e) => isEn
      ? 'Failed to save transaction: $e'
      : 'Gagal menyimpan transaksi: $e';

  // --- Sarang Thesy ---
  String get thesyNest => isEn ? "Thesy's Nest" : 'Sarang Thesy';
  String get closeNest => isEn ? "Close Thesy's Nest" : 'Tutup Sarang Thesy';
  String get openNestSemantics =>
      isEn ? "Open Thesy's Nest" : 'Buka Sarang Thesy';
  String get thesySemantics => isEn
      ? "Thesy, Thesauros mascot. Tap for money tips, swipe left or long-press to open Thesy's Nest."
      : 'Thesy maskot Thesauros. Ketuk untuk nasehat, geser ke kiri atau tekan lama untuk buka Sarang Thesy.';
  String thesySaysSemantics(String text) =>
      isEn ? 'Thesy says: $text' : 'Thesy berkata: $text';

  String greeting(DateTime now, String nickname) {
    final h = now.hour;
    final base = isEn
        ? (h >= 4 && h < 12
            ? 'Good morning'
            : h >= 12 && h < 17
                ? 'Good afternoon'
                : 'Good evening')
        : (h >= 4 && h < 11
            ? 'Selamat pagi'
            : h >= 11 && h < 15
                ? 'Selamat siang'
                : h >= 15 && h < 18
                    ? 'Selamat sore'
                    : 'Selamat malam');
    return nickname.isEmpty ? '$base!' : '$base, $nickname';
  }

  String nestSummary(int txCount, String? savingCompact) {
    if (isEn) {
      final entryWord = txCount == 1 ? 'entry' : 'entries';
      final suffix = savingCompact != null
          ? ' · Savings $savingCompact safe in chest'
          : ' · All data stored locally';
      return 'This period: $txCount $entryWord$suffix';
    }
    final suffix = savingCompact != null
        ? ' · Tabungan $savingCompact aman di peti'
        : ' · Semua data tersimpan lokal';
    return 'Periode ini: $txCount catatan$suffix';
  }

  String get amountsHiddenPill =>
      isEn ? 'Amounts Hidden' : 'Nominal Disembunyi';
  String get hideAmountsPill => isEn ? 'Hide Amounts' : 'Sembunyikan Rp';
  String get lightModePill => isEn ? 'Light Mode' : 'Mode Terang';
  String get darkModePill => isEn ? 'Dark Mode' : 'Mode Gelap';
  String get settingsTileTitle => isEn ? 'Settings' : 'Pengaturan';
  String get settingsTileSub =>
      isEn ? 'Payday, theme, language & data' : 'Gajian, tema, bahasa & data';
  String get autoLogTileTitle => isEn ? 'Auto-Log' : 'Auto-Catat';
  String get autoLogActiveSub => isEn ? 'Active · Local' : 'Aktif · Lokal';
  String get autoLogIdleSub =>
      isEn ? 'Read payment alerts' : 'Baca notif bayar';
  String get exportCsvTileTitle => isEn ? 'Export CSV' : 'Export CSV';
  String exportCsvTileSub(int n) =>
      isEn ? 'Save $n local entries' : 'Simpan $n catatan lokal';
  String get guideTileTitle => isEn ? 'Guide' : 'Panduan';
  String get guideTileSub => isEn ? 'Replay quick tour' : 'Ulangi tur singkat';
  String get aboutTileTitle => isEn ? 'About' : 'Tentang';
  String get aboutTileSub =>
      isEn ? 'Privacy · v2.0.0 · 0 internet' : 'Privasi · v2.0.0 · 0 izin';
  String get offlineFooter => isEn
      ? '100% Local on This Device · Zero Internet'
      : '100% Lokal di HP ini · Tanpa Internet';
  String get offlineSticker => '100% OFFLINE';
  String get offlineNestSub => isEn
      ? 'Zero internet permission. Your data stays only on this phone.'
      : 'Tanpa izin internet. Datamu hanya ada di HP ini.';
  String get backupTileTitle =>
      isEn ? 'Backup & Export' : 'Backup & Export';
  String get backupTileSub =>
      isEn ? 'Save & move your data' : 'Simpan & pindahkan data';
  String get feeTileTitle => isEn ? 'Move Funds' : 'Pindah Dana';
  String get feeTileSub =>
      isEn ? 'Top up & admin fees' : 'Top up & biaya admin';
  String get aboutPrivacyTileTitle =>
      isEn ? 'About & Privacy' : 'Tentang & Privasi';
  String get aboutPrivacyTileSub =>
      isEn ? 'Version, licenses & data' : 'Versi, lisensi & data';
  String get themeCycleLabel => isEn ? 'Theme' : 'Tema';
  String get nestDefaultGreeting =>
      isEn ? 'Hello, chest keeper' : 'Halo, penjaga peti';

  // --- Spending Map (Peta Pengeluaran) ---
  String get spendingMapTitle =>
      isEn ? 'Spending Map' : 'Peta Pengeluaran';
  String get periodThis => isEn ? 'This period' : 'Periode ini';
  String get periodVsPrev => isEn ? 'vs Prev' : 'vs Lalu';
  String get planVsActual =>
      isEn ? 'Plan vs actual' : 'Rencana vs kenyataan';
  String get timeMapTitle => isEn ? 'Time map' : 'Peta waktu';
  String get placesAndHabitsTitle =>
      isEn ? 'Places & habits' : 'Tempat & kebiasaan';
  String get othersLabel => isEn ? 'Others' : 'Lainnya';
  String get adminFeeBucketName => isEn ? 'Admin Fee' : 'Biaya Admin';
  String get overSticker => isEn ? 'OVER' : 'JEBOL';
  String get saveSticker => isEn ? 'SAVE' : 'TABUNG';
  String get lessToMore => isEn ? 'Less → More' : 'Sedikit → Banyak';
  String habitHalfSaving(String amt) =>
      isEn ? 'Cut in half → save $amt' : 'Kurangi separuh → hemat $amt';
  String get emptyMapBody => isEn
      ? "The map is still empty. Log your first expense and I'll chart where your money goes."
      : 'Petanya masih kosong. Catat pengeluaran pertamamu, nanti aku gambarkan ke mana uangmu pergi.';
  String get logExpenseBtn =>
      isEn ? 'Log expense' : 'Catat pengeluaran';
  String bucketDetailOf(String spent, String alloc) =>
      isEn ? '$spent spent of $alloc budget' : '$spent terpakai dari jatah $alloc';
  String get last4Periods =>
      isEn ? 'Last 4 periods' : '4 periode terakhir';
  String get merchantsInBucket =>
      isEn ? 'Where in this bucket' : 'Tempat belanja di pos ini';
  String get noTxThisDay =>
      isEn ? 'No expenses on this day' : 'Tidak ada pengeluaran hari ini';

  // --- Quick Entry Sheet 2.0 & Move Funds ---
  String get bannerExpense =>
      isEn ? 'Coins ready to fly out' : 'Koin siap terbang keluar';
  String get bannerIncome =>
      isEn ? 'Straight into the chest!' : 'Masuk ke peti!';
  String get bannerTransfer => isEn
      ? 'Just moving places, chest stays full'
      : 'Cuma pindah tempat, isi peti tetap';
  String get todayChip => isEn ? 'Today' : 'Hari ini';
  String get yesterdayChip => isEn ? 'Yesterday' : 'Kemarin';
  String get pickDateChip => isEn ? 'Pick' : 'Pilih';
  String get fromAccountLabel => isEn ? 'From' : 'Dari';
  String get toAccountLabel => isEn ? 'To' : 'Ke';
  String get fromAccountHint => isEn ? 'e.g. BCA' : 'Mis. BCA';
  String get toAccountHint => isEn ? 'e.g. GoPay' : 'Mis. GoPay';
  String get adminFeeLabel => isEn ? 'Admin fee' : 'Biaya admin';
  String get freeFee => isEn ? 'Free' : 'Gratis';
  String get otherFee => isEn ? 'Other' : 'Lainnya';
  String get saveTransfer =>
      isEn ? 'Save Move Funds' : 'Simpan Pindah Dana';
  String get adminFeePresetsTitle =>
      isEn ? 'Quick Admin Fee Presets' : 'Pilihan Cepat Biaya Admin';
  String get adminFeePresetsSub => isEn
      ? 'Customize quick fee chips for Move Funds'
      : 'Atur nominal chip cepat untuk Pindah Dana';
  String get quickRepeatTitle =>
      isEn ? 'Quick repeat' : 'Ulang cepat';

  // --- Settings Screen ---
  String get settingsTitle => isEn ? 'Settings' : 'Pengaturan';
  String get secFinance => isEn ? 'Finance' : 'Keuangan';
  String get paydayAndBudget =>
      isEn ? 'Payday & Budget' : 'Tanggal Gajian & Modal';
  String paydayAndBudgetAutoSub(int day) => isEn
      ? 'Starts day $day · Auto from income'
      : 'Mulai tgl $day · Modal otomatis';
  String paydayAndBudgetManualSub(int day, String amt) =>
      isEn ? 'Starts day $day · Manual $amt' : 'Mulai tgl $day · Manual $amt';
  String get adjustBalanceTitle =>
      isEn ? 'Adjust Actual Balance' : 'Sesuaikan Saldo Aktual';
  String adjustBalanceSub(String amt) =>
      isEn ? 'Current balance $amt' : 'Saldo saat ini $amt';
  String adjustBalanceCurrent(String amt) => isEn
      ? 'Current balance in Thesauros: $amt'
      : 'Saldo di Thesauros saat ini: $amt';
  String get adjustBalanceInputLabel => isEn
      ? 'Actual money you currently hold'
      : 'Uang sebenarnya yang kamu pegang';
  String get adjustBalanceExact =>
      isEn ? 'Balance matches exactly.' : 'Saldo sudah sama persis.';
  String adjustBalanceDiffNote(String diff) => isEn
      ? 'Difference $diff will be logged as "Balance Adjustment".'
      : 'Selisih $diff akan dicatat sebagai "Koreksi Saldo".';
  String get saveAdjustment => isEn ? 'Save Adjustment' : 'Simpan Koreksi';
  String adjustmentRecordedSnack(String diff) => isEn
      ? 'Balance adjustment $diff logged.'
      : 'Koreksi saldo $diff dicatat.';
  String get secLogging =>
      isEn ? 'Logging & Reminders' : 'Pencatatan & Pengingat';
  String get autoCapTileTitle =>
      isEn ? 'Auto-Log Notifications' : 'Auto-Catat Notifikasi';
  String get autoCapTileOnSub => isEn
      ? 'Active · Reads bank & e-wallet alerts 100% locally'
      : 'Aktif · Baca notif bank & e-wallet 100% lokal';
  String get autoCapTileOffSub => isEn
      ? 'Off · Tap to enable or test parser'
      : 'Nonaktif · Tap untuk aktifkan atau uji parser';
  String get recapTileTitle =>
      isEn ? 'Start-of-Period Recap' : 'Rekap Awal Periode';
  String recapTileSub(int day) => isEn
      ? 'Local alert on day $day at 09:00'
      : 'Notif lokal tiap tgl $day jam 09:00';
  String get secAppearance => isEn ? 'Appearance & Thesy' : 'Tampilan & Thesy';
  String get appThemeLabel => isEn ? 'App Theme' : 'Tema Aplikasi';
  String get themeLight => isEn ? 'Light' : 'Terang';
  String get themeDark => isEn ? 'Dark' : 'Gelap';
  String get themeSystem => isEn ? 'System' : 'Sistem';
  String get appLanguageLabel => isEn ? 'App Language' : 'Bahasa Aplikasi';
  String get langSystem => isEn ? 'System' : 'Sistem';
  String get langIndonesian => 'Indonesia';
  String get langEnglish => 'English';
  String get hideAmountsTitle =>
      isEn ? 'Hide Amounts' : 'Sembunyikan Nominal';
  String get hideAmountsSub => isEn
      ? 'Show Rp •••••• for privacy in public places'
      : 'Tampilkan Rp •••••• agar aman dibuka di tempat umum';
  String get nicknameTitle => isEn ? 'Nickname' : 'Nama Panggilan';
  String get nicknameUnset =>
      isEn ? 'Not set (optional)' : 'Belum diatur (opsional)';
  String get nicknameHint => isEn ? 'e.g. Alex' : 'Mis. Rafie';
  String get nicknameHelper => isEn
      ? "Used by Thesy to greet you in Thesy's Nest."
      : 'Dipakai Thesy untuk menyapamu di Sarang Thesy.';
  String get thesyMotionLabel => isEn ? 'Thesy Animation' : 'Animasi Thesy';
  String get motionNormal => 'Normal';
  String get motionReduced => isEn ? 'Reduced' : 'Kurangi';
  String get motionHidden => isEn ? 'Hidden' : 'Sembunyikan';
  String get thesyBubbleTitle =>
      isEn ? 'Thesy Advice Bubbles' : 'Bubble Nasehat Thesy';
  String get thesyBubbleSub => isEn
      ? 'Show money tips when tapping Thesy'
      : 'Munculkan saran keuangan saat Thesy diketuk';
  String get secSecurity => isEn ? 'Security & Data' : 'Keamanan & Data';
  String get exportCsvTitle =>
      isEn ? 'Export Transactions (CSV)' : 'Export Transaksi (CSV)';
  String exportCsvSub(int n) => isEn
      ? 'Save $n entries to a 100% local CSV file'
      : 'Simpan $n catatan ke file CSV 100% lokal';
  String exportCsvSuccess(String file, int n) => isEn
      ? 'Saved $file ($n transactions).'
      : 'Berhasil menyimpan $file ($n transaksi).';
  String get exportCsvCanceled =>
      isEn ? 'CSV export canceled.' : 'Export CSV dibatalkan.';
  String get resetAllTitle => isEn ? 'Delete All Data' : 'Hapus Semua Data';
  String get resetAllSub => isEn
      ? 'Reset all transactions, buckets, and settings'
      : 'Reset seluruh catatan, pos, dan pengaturan';
  String get resetDialogTitle =>
      isEn ? 'Delete All Data?' : 'Hapus Semua Data?';
  String get resetDialogBody => isEn
      ? 'All transactions, custom budget buckets, balance, and settings will be permanently erased from this phone. This action cannot be undone.'
      : 'Seluruh transaksi, pos alokasi kustom, saldo, dan pengaturan akan dihapus permanen dari HP ini. Tindakan ini tidak bisa dibatalkan.';
  String get resetConfirmWord => isEn ? 'DELETE' : 'HAPUS';
  String get resetConfirmLabel =>
      isEn ? 'Type DELETE to confirm' : 'Ketik HAPUS untuk konfirmasi';
  String get deletePermanently =>
      isEn ? 'Delete Permanently' : 'Hapus Permanen';
  String get secHelp => isEn ? 'Help & Guides' : 'Bantuan & Panduan';
  String get guideBerandaTitle =>
      isEn ? 'Meet the Home Screen' : 'Kenalan dengan Beranda';
  String get guideBerandaSub => isEn
      ? "5-step tour of balance, daily limit & Thesy's Nest"
      : 'Tur 5 langkah saldo, batas harian & Sarang Thesy';
  String get guideAlokasiTitle =>
      isEn ? 'How to set budget allocation' : 'Cara mengatur alokasi modal';
  String get guideAlokasiSub => isEn
      ? '3 steps for budget, custom presets & adding buckets'
      : '3 langkah atur modal, pola kustom & tambah pos';
  String get guideRiwayatTitle =>
      isEn ? 'Using Calendar & History' : 'Memakai kalender dan Riwayat';
  String get guideRiwayatSub => isEn
      ? '2 steps for filtering entries & daily calendar'
      : '2 langkah filter catatan & kalender harian';
  String get guideAutoCatatTitle =>
      isEn ? 'Auto-Log & Widget' : 'Auto-Catat dan Widget';
  String get guideAutoCatatSub => isEn
      ? 'Quick guide + shortcut to permission settings'
      : 'Panduan singkat + pintasan pengaturan izin';
  String get guideWidgetOnlyTitle =>
      isEn ? 'Home Screen Widget' : 'Widget Layar Utama';
  String get guideWidgetOnlySub => isEn
      ? 'Quick guide to add Thesauros widget on home screen'
      : 'Cara pasang widget catat cepat di layar utama HP';
  String get secAbout => isEn ? 'About' : 'Tentang';
  String get aboutRowTitle =>
      isEn ? 'Privacy & Version 2.0.0' : 'Privasi & Versi 2.0.0';
  String get aboutRowSub => isEn
      ? '100% local on this phone · Zero internet permission'
      : '100% lokal di HP ini · Tanpa izin internet';
  String get aboutVersionSub =>
      isEn ? 'Version 2.0.0 · 100% Local' : 'Versi 2.0.0 · 100% Lokal';
  String get aboutPrivacyBody => isEn
      ? 'All your financial records stay strictly on this phone. Thesauros has zero internet permission, no accounts, and no trackers.'
      : 'Semua catatan keuanganmu hanya tersimpan di HP ini. Thesauros tidak memiliki izin internet, tanpa akun, dan tanpa pelacak.';
  String get openSourceLicenses =>
      isEn ? 'Open Source Licenses' : 'Lisensi Open Source';

  // --- Onboarding ---
  String get onboardingHeadline => isEn
      ? 'Guard Your Chest, Track Every Coin'
      : 'Jaga Petimu, Pantau Setiap Koinmu';
  String get onboardingSub => isEn
      ? 'Enter the money you hold today, split it into budget buckets by percentage, and let Thesy keep your spending safe.'
      : 'Masukkan uang yang kamu pegang sekarang, bagi ke pos kebutuhan pakai persentase, dan biarkan Thesy menjaga pengeluaranmu tetap aman.';
  String get onboardingHoldQuestion => isEn
      ? 'How much money do you hold right now?'
      : 'Berapa uang yang kamu pegang sekarang?';
  String get onboardingHoldHint => isEn
      ? "Logged as Opening Balance (won't inflate your period income stats)."
      : 'Dicatat sebagai Saldo Awal (tidak menggelembungkan statistik pemasukan).';
  String onboardingEndOfPeriod(int days) => isEn
      ? 'Near end of period ($days ${days == 1 ? 'day' : 'days'} left). Use this money for:'
      : 'Akhir periode (sisa $days hari). Uang ini untuk:';
  String onboardingRestOf(String label) =>
      isEn ? 'Rest of $label' : 'Sisa $label';
  String onboardingNextPeriod(String label) =>
      isEn ? '$label Period' : 'Periode $label';
  String get onboardingPresetTitle =>
      isEn ? 'Starting Allocation Preset:' : 'Pola Persentase Awal:';
  String get onboardingPresetStd => isEn
      ? 'Standard (Food 30% • Daily 25%)'
      : 'Standar (Makan 30% • Harian 25%)';
  String get onboardingPreset503020 => isEn
      ? '50 / 30 / 20 Method (Needs • Savings)'
      : 'Metode 50 / 30 / 20 (Pokok • Nabung)';
  String get onboardingStartBtn =>
      isEn ? 'Open Chest & Start →' : 'Buka Peti & Mulai →';
  String get onboardingStartSemantics =>
      isEn ? 'Open Chest and Start' : 'Buka Peti dan Mulai';
  String get onboardingOfflineNote => isEn
      ? '100% stored locally on your phone (Offline SQLite)'
      : '100% tersimpan lokal di HP kamu (SQLite Offline)';

  // --- Interactive Guide ---
  String get swipeTag => isEn ? 'Swipe' : 'Geser';
  String get guideStepHero => isEn
      ? 'This is your chest. Swipe the card to browse other months.'
      : 'Ini petimu. Geser kartunya untuk lihat bulan lain.';
  String get guideStepSafeDaily => isEn
      ? "This is today's safe spending limit. Your savings are already set aside."
      : 'Angka ini batas jajan aman hari ini. Tabunganmu sudah aku pisahkan.';
  String get guideStepFab => isEn
      ? 'Log entries here. Long-press to quickly choose income or expense.'
      : 'Catat di sini. Tekan lama untuk pilih masuk atau keluar.';
  String get guideStepThesySwipe => isEn
      ? "Try swiping me left to open Thesy's Nest!"
      : 'Coba geser aku ke kiri untuk buka Sarang Thesy!';
  String get guideStepAllocTab => isEn
      ? 'Manage your budget splits here. Happy guarding your chest!'
      : 'Atur pembagian uangmu di sini. Selamat menjaga peti!';
  String get guideStepAllocCapital => isEn
      ? 'Set your period budget and payday here. Bucket amounts update automatically.'
      : 'Atur modal periode dan tanggal gajian di sini. Persentase tiap pos terhitung otomatis.';
  String get guideStepAllocPreset => isEn
      ? 'Pick Standard, 50/30/20, or tap + Custom to craft your own buckets.'
      : 'Pilih pola Standar, 50/30/20, atau ketuk + Kustom untuk menyusun pos versimu sendiri.';
  String get guideStepAllocAdd => isEn
      ? 'Want to add one extra bucket quickly? Tap + New Bucket at the top right.'
      : 'Mau tambah satu pos ekstra dengan cepat? Ketuk + Pos Baru di pojok kanan atas.';
  String get guideStepTxFilter => isEn
      ? 'Filter All, Expense, or Income. Swipe an item left to delete or long-press to Log Again.'
      : 'Saring catatan Semua, Keluar, atau Masuk. Geser transaksi ke kiri untuk hapus atau tekan lama untuk Catat Lagi.';
  String get guideStepTxCalendar => isEn
      ? 'Tap this calendar icon to see your daily spending in calendar view.'
      : 'Ketuk ikon kalender ini untuk melihat pengeluaran harianmu dalam tampilan kalender.';

  // --- Auto-Catat & Widget Guide Sheet ---
  String get autoGuideTitle =>
      isEn ? 'Auto-Log & Widget' : 'Auto-Catat & Widget';
  String get autoGuideSubtitle => isEn
      ? 'Log expenses faster, still 100% local.'
      : 'Catat pengeluaran lebih cepat, tetap 100% lokal.';
  String get autoGuideBullet1Title => isEn
      ? '1. Auto-Log Bank & E-Wallet Alerts'
      : '1. Auto-Catat Notifikasi Bank & E-Wallet';
  String get autoGuideBullet1Body => isEn
      ? 'When a payment alert arrives (QRIS, GoPay, DANA, BCA, etc.), Thesauros logs it into "Uncategorized" offline. Just tap a bucket once on Home or the Widget.'
      : 'Saat ada notifikasi pembayaran berhasil (QRIS, GoPay, DANA, BCA, dll), Thesauros otomatis mencatatnya ke antrean "Belum dialokasikan" tanpa internet. Kamu tinggal tap 1x pos-nya di Beranda atau Widget.';
  String get autoGuideBullet2Title => isEn
      ? '2. Android Home Screen Widget'
      : '2. Widget Layar Utama Android';
  String get autoGuideBullet2Body => isEn
      ? 'Long-press your home screen → Widgets → find Thesauros. View your daily safe limit, quick-log expenses, or assign Auto-Log items straight from your home screen.'
      : 'Tekan lama layar utama HP-mu → pilih Widget → cari Thesauros. Kamu bisa lihat jatah aman harian, catat cepat, atau alokasikan pengeluaran Auto-Catat langsung dari homescreen.';
  String get widgetOnlyBulletTitle => isEn
      ? 'Android Home Screen Widget'
      : 'Widget Layar Utama Android';
  String get widgetOnlyBulletBody => isEn
      ? 'Long-press your home screen → Widgets → find Thesauros. View your daily safe limit and quick-log expenses straight to any budget bucket from your home screen.'
      : 'Tekan lama layar utama HP-mu → pilih Widget → cari Thesauros. Kamu bisa lihat jatah aman harian dan catat pengeluaran langsung ke pos mana pun dari homescreen.';
  String get openAutoLogSettingsBtn => isEn
      ? 'Open Auto-Log Settings'
      : 'Buka Pengaturan Auto-Catat';
}

extension AppStringsX on BuildContext {
  /// Subscribes to language changes for use inside `build()`.
  AppStrings get s => watch<FinanceProvider>().strings;

  /// Non-listening read for callbacks and one-shot handlers.
  AppStrings get sRead => read<FinanceProvider>().strings;
}
