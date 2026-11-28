class ServiceModel {
  final String id;
  final String name;
  final String unitType; // 'KILOAN', 'SATUAN', 'METER'
  final num price;
  final int duration; // durasi angka (misal: 2, 6, 24)
  final String durationUnit; // 'HARI' atau 'JAM'
  final String? description; // keterangan/deskripsi layanan
  final DateTime? createdAt;

  ServiceModel({
    required this.id,
    required this.name,
    required this.unitType,
    required this.price,
    this.duration = 2,
    this.durationUnit = 'HARI',
    this.description,
    this.createdAt,
  });

  bool get isKiloan {
    final u = unitType.toUpperCase();
    return u == 'KILOAN' || u == 'KG';
  }

  bool get isSatuan {
    final u = unitType.toUpperCase();
    return u == 'SATUAN' || u == 'PCS';
  }

  bool get isMeter {
    final u = unitType.toUpperCase();
    return u == 'METER' || u == 'M';
  }

  String get unitDisplayName {
    if (isKiloan) return 'Kg';
    if (isMeter) return 'Meter';
    return 'Pcs';
  }

  String get durationDisplayName {
    final unit = durationUnit.toUpperCase() == 'JAM' ? 'Jam' : 'Hari';
    return '$duration $unit';
  }

  /// Hitung estimasi waktu selesai dari waktu tertentu (default: sekarang)
  DateTime calculateEstimatedCompletion([DateTime? fromTime]) {
    final base = fromTime ?? DateTime.now();
    if (durationUnit.toUpperCase() == 'JAM') {
      return base.add(Duration(hours: duration));
    } else {
      return base.add(Duration(days: duration));
    }
  }

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    return ServiceModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      unitType: json['unit_type'] ?? 'KILOAN',
      price: json['price'] ?? 0,
      duration: json['duration'] != null ? (json['duration'] as num).toInt() : 2,
      durationUnit: json['duration_unit'] ?? 'HARI',
      description: json['description'],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'unit_type': unitType,
      'price': price,
      'duration': duration,
      'duration_unit': durationUnit,
      if (description != null) 'description': description,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }
}
