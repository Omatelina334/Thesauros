class Wallet {
  final int? id;
  final String name;
  final String type; // 'cash', 'bank', 'ewallet'
  final double balance;
  final int colorValue;
  final int iconCodePoint;

  const Wallet({
    this.id,
    required this.name,
    required this.type,
    required this.balance,
    required this.colorValue,
    required this.iconCodePoint,
  });

  Wallet copyWith({
    int? id,
    String? name,
    String? type,
    double? balance,
    int? colorValue,
    int? iconCodePoint,
  }) {
    return Wallet(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      colorValue: colorValue ?? this.colorValue,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'type': type,
      'balance': balance,
      'color_value': colorValue,
      'icon_code_point': iconCodePoint,
    };
  }

  factory Wallet.fromMap(Map<String, dynamic> map) {
    return Wallet(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: map['type'] as String,
      balance: (map['balance'] as num).toDouble(),
      colorValue: map['color_value'] as int,
      iconCodePoint: map['icon_code_point'] as int,
    );
  }

  String get typeLabel {
    switch (type) {
      case 'bank':
        return 'Rekening Bank';
      case 'ewallet':
        return 'E-Wallet';
      default:
        return 'Tunai';
    }
  }
}
