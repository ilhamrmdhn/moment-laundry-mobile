import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laundry/core/constants/app_icons.dart';
import 'package:laundry/models/service_model.dart';

void main() {
  group('ServiceModel Unit, Duration, and Description Tests', () {
    test('ServiceModel properly recognizes Kg, Pcs, and Meter units', () {
      final kiloanService = ServiceModel(
        id: '1',
        name: 'Cuci Komplit Reguler',
        unitType: 'KILOAN',
        price: 7000,
        duration: 2,
        durationUnit: 'HARI',
        description: 'Cuci bersih, setrika uap, pewangi',
      );

      expect(kiloanService.isKiloan, isTrue);
      expect(kiloanService.isSatuan, isFalse);
      expect(kiloanService.isMeter, isFalse);
      expect(kiloanService.unitDisplayName, equals('Kg'));
      expect(kiloanService.durationDisplayName, equals('2 Hari'));

      final satuanService = ServiceModel(
        id: '2',
        name: 'Jas Pria Formal',
        unitType: 'SATUAN',
        price: 35000,
        duration: 3,
        durationUnit: 'HARI',
      );

      expect(satuanService.isSatuan, isTrue);
      expect(satuanService.unitDisplayName, equals('Pcs'));

      final meterService = ServiceModel(
        id: '3',
        name: 'Gorden Tebal',
        unitType: 'METER',
        price: 15000,
        duration: 24,
        durationUnit: 'JAM',
        description: 'Pembersihan serat gorden per meter',
      );

      expect(meterService.isMeter, isTrue);
      expect(meterService.unitDisplayName, equals('Meter'));
      expect(meterService.durationDisplayName, equals('24 Jam'));
    });

    test('calculateEstimatedCompletion works accurately for Jam and Hari', () {
      final baseTime = DateTime(2026, 10, 27, 10, 0, 0);

      final dailyService = ServiceModel(
        id: '1',
        name: 'Reguler',
        unitType: 'KILOAN',
        price: 7000,
        duration: 2,
        durationUnit: 'HARI',
      );

      final dailyEst = dailyService.calculateEstimatedCompletion(baseTime);
      expect(dailyEst, equals(DateTime(2026, 10, 29, 10, 0, 0)));

      final hourlyService = ServiceModel(
        id: '2',
        name: 'Express Kilat',
        unitType: 'KILOAN',
        price: 12000,
        duration: 6,
        durationUnit: 'JAM',
      );

      final hourlyEst = hourlyService.calculateEstimatedCompletion(baseTime);
      expect(hourlyEst, equals(DateTime(2026, 10, 27, 16, 0, 0)));
    });

    test('ServiceModel serialization and deserialization retains all fields', () {
      final original = ServiceModel(
        id: 'svc-123',
        name: 'Cuci Karpet Mewah',
        unitType: 'METER',
        price: 20000,
        duration: 3,
        durationUnit: 'HARI',
        description: 'Dry cleaning dan vacuum khusus karpet',
      );

      final json = original.toJson();
      final reconstructed = ServiceModel.fromJson(json);

      expect(reconstructed.id, equals('svc-123'));
      expect(reconstructed.name, equals('Cuci Karpet Mewah'));
      expect(reconstructed.unitType, equals('METER'));
      expect(reconstructed.price, equals(20000));
      expect(reconstructed.duration, equals(3));
      expect(reconstructed.durationUnit, equals('HARI'));
      expect(reconstructed.description, equals('Dry cleaning dan vacuum khusus karpet'));
    });

    test('AppIcons returns consistent Material vector icons for all unit types', () {
      expect(AppIcons.getServiceVectorIcon('KILOAN'), equals(Icons.scale_rounded));
      expect(AppIcons.getServiceVectorIcon('KG'), equals(Icons.scale_rounded));
      expect(AppIcons.getServiceVectorIcon('SATUAN'), equals(Icons.dry_cleaning_rounded));
      expect(AppIcons.getServiceVectorIcon('PCS'), equals(Icons.dry_cleaning_rounded));
      expect(AppIcons.getServiceVectorIcon('METER'), equals(Icons.straighten_rounded));
      expect(AppIcons.getServiceVectorIcon('M'), equals(Icons.straighten_rounded));
    });
  });


}
