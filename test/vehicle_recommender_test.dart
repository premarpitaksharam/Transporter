import 'package:flutter_test/flutter_test.dart';
import 'package:transporter/data/mock/mock_vehicle_categories.dart';
import 'package:transporter/data/models/cargo_item.dart';
import 'package:transporter/data/models/enums.dart';
import 'package:transporter/domain/vehicle_recommender.dart';

/// Helper to build an item quickly in tests.
CargoItem item({
  String name = 'Box',
  int qty = 1,
  double l = 50,
  double w = 40,
  double h = 40,
  LengthUnit unit = LengthUnit.cm,
  double weight = 10,
  WeightUnit weightUnit = WeightUnit.kg,
  GoodsType type = GoodsType.general,
}) =>
    CargoItem(
      id: name,
      name: name,
      category: 'Test',
      goodsType: type,
      quantity: qty,
      length: l,
      width: w,
      height: h,
      lengthUnit: unit,
      weightPerItem: weight,
      weightUnit: weightUnit,
    );

void main() {
  const recommender = VehicleRecommender();
  RecommendationResult run(List<CargoItem> items) =>
      recommender.recommend(items, mockVehicleCategories);

  test('a few small cartons get the smallest vehicle', () {
    final r = run([item(qty: 5)]);
    expect(r.needsClarification, isFalse);
    expect(r.recommended!.id, 'veh-3w');
  });

  test('never exceeds payload: 800 kg skips the 500 and 750 kg vehicles', () {
    final r = run([item(qty: 16, weight: 50)]); // 800 kg
    expect(r.recommended!.payloadKg, greaterThanOrEqualTo(800));
    for (final v in r.suitable) {
      expect(v.payloadKg, greaterThanOrEqualTo(800));
    }
  });

  test('fragile goods require a closed body', () {
    final r = run([item(type: GoodsType.fragile)]);
    expect(r.recommended!.bodyType, VehicleBodyType.closed);
    expect(r.recommended!.id, 'veh-mini-closed');
  });

  test('a long item needs a vehicle long enough (rotation allowed)', () {
    // 3.5 m pipe: too long for a 2.5 m pickup, but fits a 14 ft truck.
    final r = run([item(l: 3.5, w: 0.1, h: 0.1, unit: LengthUnit.metre, weight: 40)]);
    expect(r.recommended!.lengthM, greaterThanOrEqualTo(3.5));
  });

  test('upright item cannot be tipped on its side to fit', () {
    // 1.45 m tall machine: tipping it would fit a 1.2 m high vehicle,
    // but machinery must stay upright.
    final r = run([
      item(l: 1.0, w: 0.8, h: 1.45, unit: LengthUnit.metre, weight: 200,
          type: GoodsType.machinery),
    ]);
    expect(r.recommended!.heightM, greaterThanOrEqualTo(1.45));
  });

  test('volume uses a packing efficiency, not 100% of space', () {
    // 3W cargo volume ≈ 2.87 m³; 75% ≈ 2.15 m³. 2.5 m³ must not fit.
    final r = run([item(qty: 20, l: 50, w: 50, h: 50, weight: 5)]); // 2.5 m³
    expect(r.recommended!.id, isNot('veh-3w'));
  });

  test('units are converted: 2 tonne = 2000 kg', () {
    final r = run([item(weight: 2, weightUnit: WeightUnit.tonne, l: 1, w: 1, h: 1, unit: LengthUnit.metre)]);
    expect(r.recommended!.payloadKg, greaterThanOrEqualTo(2000));
  });

  test('asks for clarification when a dimension looks like a unit mistake', () {
    final r = run([item(l: 60, w: 40, h: 40, unit: LengthUnit.metre)]);
    expect(r.needsClarification, isTrue);
    expect(r.recommended, isNull);
  });

  test('asks for clarification when the weight is impossible for the size', () {
    final r = run([item(l: 10, w: 10, h: 10, weight: 500)]); // 500 kg in 1 litre
    expect(r.needsClarification, isTrue);
  });

  test('asks for clarification when there are no items', () {
    expect(run([]).needsClarification, isTrue);
  });

  test('no vehicle when the load exceeds the largest payload', () {
    final r = run([item(qty: 30, l: 1, w: 1, h: 1, unit: LengthUnit.metre, weight: 1000)]);
    expect(r.recommended, isNull);
    expect(r.needsClarification, isFalse);
  });
}
