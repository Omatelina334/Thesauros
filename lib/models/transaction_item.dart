enum TransactionType { income, expense, transfer }

class TransactionItem {
  final int? id;
  final TransactionType type;
  final double amount;
  final int walletId;
  final int? toWalletId;
  final int? bucketId;
  final String title;
  final String note;
  final DateTime date;
  final bool isOpening;
  final String source; // 'manual', 'widget', 'opening', 'adjustment', 'auto:<Source>'
  final String? groupId; // Links Pindah Dana transfer + Biaya Admin fee row

  const TransactionItem({
    this.id,
    required this.type,
    required this.amount,
    required this.walletId,
    this.toWalletId,
    this.bucketId,
    required this.title,
    this.note = '',
    required this.date,
    this.isOpening = false,
    this.source = 'manual',
    this.groupId,
  });

  bool get isAutoCaptured =>
      source.startsWith('auto:') || note.startsWith('auto:');

  String? get autoSourceName {
    if (source.startsWith('auto:')) return source.substring(5);
    if (note.startsWith('auto:')) return note.substring(5);
    return null;
  }

  TransactionItem copyWith({
    int? id,
    bool clearId = false,
    TransactionType? type,
    double? amount,
    int? walletId,
    int? toWalletId,
    int? bucketId,
    bool clearBucketId = false,
    String? title,
    String? note,
    DateTime? date,
    bool? isOpening,
    String? source,
    String? groupId,
    bool clearGroupId = false,
  }) {
    return TransactionItem(
      id: clearId ? null : (id ?? this.id),
      type: type ?? this.type,
      amount: amount ?? this.amount,
      walletId: walletId ?? this.walletId,
      toWalletId: toWalletId ?? this.toWalletId,
      bucketId: clearBucketId ? null : (bucketId ?? this.bucketId),
      title: title ?? this.title,
      note: note ?? this.note,
      date: date ?? this.date,
      isOpening: isOpening ?? this.isOpening,
      source: source ?? this.source,
      groupId: clearGroupId ? null : (groupId ?? this.groupId),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'type': type.name,
      'amount': amount.round(),
      'wallet_id': walletId,
      'to_wallet_id': toWalletId,
      'bucket_id': bucketId,
      'title': title,
      'note': note,
      'date': date.toIso8601String(),
      'is_opening': isOpening ? 1 : 0,
      'source': source,
      'group_id': groupId,
    };
  }

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    final typeStr = map['type'] as String;
    final parsedType = TransactionType.values.firstWhere(
      (e) => e.name == typeStr,
      orElse: () => TransactionType.expense,
    );
    final rawNote = (map['note'] as String?) ?? '';
    final rawSource = (map['source'] as String?) ??
        (rawNote.startsWith('auto:') ? rawNote : 'manual');
    return TransactionItem(
      id: map['id'] as int?,
      type: parsedType,
      amount: (map['amount'] as num).toDouble(),
      walletId: map['wallet_id'] as int,
      toWalletId: map['to_wallet_id'] as int?,
      bucketId: map['bucket_id'] as int?,
      title: map['title'] as String,
      note: rawNote,
      date: DateTime.parse(map['date'] as String),
      isOpening: ((map['is_opening'] as int?) ?? 0) == 1,
      source: rawSource,
      groupId: map['group_id'] as String?,
    );
  }
}
