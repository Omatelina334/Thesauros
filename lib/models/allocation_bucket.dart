class AllocationBucket {
  final int? id;
  final String name;
  final double percentage; // 0.0 - 100.0
  final int colorValue;
  final int iconCodePoint;
  final int sortOrder;
  final bool archived;
  final bool isSaving;
  final bool isSystem;

  const AllocationBucket({
    this.id,
    required this.name,
    required this.percentage,
    required this.colorValue,
    required this.iconCodePoint,
    this.sortOrder = 0,
    this.archived = false,
    this.isSaving = false,
    this.isSystem = false,
  });

  AllocationBucket copyWith({
    int? id,
    bool clearId = false,
    String? name,
    double? percentage,
    int? colorValue,
    int? iconCodePoint,
    int? sortOrder,
    bool? archived,
    bool? isSaving,
    bool? isSystem,
  }) {
    return AllocationBucket(
      id: clearId ? null : (id ?? this.id),
      name: name ?? this.name,
      percentage: percentage ?? this.percentage,
      colorValue: colorValue ?? this.colorValue,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      sortOrder: sortOrder ?? this.sortOrder,
      archived: archived ?? this.archived,
      isSaving: isSaving ?? this.isSaving,
      isSystem: isSystem ?? this.isSystem,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'percentage': percentage,
      'color_value': colorValue,
      'icon_code_point': iconCodePoint,
      'sort_order': sortOrder,
      'archived': archived ? 1 : 0,
      'is_saving': isSaving ? 1 : 0,
      'is_system': isSystem ? 1 : 0,
    };
  }

  factory AllocationBucket.fromMap(Map<String, dynamic> map) {
    return AllocationBucket(
      id: map['id'] as int?,
      name: map['name'] as String,
      percentage: (map['percentage'] as num).toDouble(),
      colorValue: map['color_value'] as int,
      iconCodePoint: map['icon_code_point'] as int,
      sortOrder: (map['sort_order'] as int?) ?? 0,
      archived: ((map['archived'] as int?) ?? 0) == 1,
      isSaving: ((map['is_saving'] as int?) ?? 0) == 1,
      isSystem: ((map['is_system'] as int?) ?? 0) == 1,
    );
  }

  double allocatedAmount(double baseCapital) {
    if (baseCapital <= 0 || percentage <= 0) return 0;
    return baseCapital * (percentage / 100.0);
  }
}
