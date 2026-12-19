import '../data/models/cargo_item.dart';
import '../data/models/enums.dart';
import '../data/models/vehicle_category.dart';

/// Totals for the whole consignment.
class CargoSummary {
  const CargoSummary({
    required this.totalWeightKg,
    required this.totalVolumeM3,
    required this.totalPieces,
    required this.longestSideM,
    required this.needsClosedBody,
    required this.hasUprightItems,
  });

  final double totalWeightKg;
  final double totalVolumeM3;
  final int totalPieces;
  final double longestSideM;
  final bool needsClosedBody;
  final bool hasUprightItems;
}

/// Why a vehicle was ruled out (shown under "Why not smaller?").
class VehicleRejection {
  const VehicleRejection(this.vehicle, this.reason);
  final VehicleCategory vehicle;
  final String reason;
}

class RecommendationResult {
  const RecommendationResult({
    required this.summary,
    required this.suitable,
    required this.rejected,
    required this.clarifications,
  });

  final CargoSummary? summary;

  /// Vehicles that can safely carry everything, smallest first.
  final List<VehicleCategory> suitable;
  final List<VehicleRejection> rejected;

  /// Questions for the customer when the information looks wrong or is
  /// missing. If not empty, we do NOT recommend anything.
  final List<String> clarifications;

  bool get needsClarification => clarifications.isNotEmpty;
  VehicleCategory? get recommended => suitable.isEmpty ? null : suitable.first;
}

/// Picks the smallest vehicle that can SAFELY carry the cargo.
///
/// A vehicle is suitable only if ALL of these are true:
///  1. Total weight ≤ the vehicle's maximum permitted payload (never exceeded).
///  2. Every single item physically fits inside the loading space
///     (trying every orientation, except "keep upright" goods which may only
///     be turned on the floor).
///  3. Total volume ≤ [packingEfficiency] × loading volume — real loads
///     leave gaps, so 100 % volume use is impossible.
///  4. Items that cannot be stacked (fragile, electronics, machinery) fit on
///     the floor: their total footprint ≤ [floorEfficiency] × floor area.
///  5. Goods that must be covered (fragile, electronics, perishable) get a
///     closed-body vehicle.
class VehicleRecommender {
  const VehicleRecommender({
    this.packingEfficiency = 0.75,
    this.floorEfficiency = 0.85,
  });

  final double packingEfficiency;
  final double floorEfficiency;

  RecommendationResult recommend(
    List<CargoItem> items,
    List<VehicleCategory> vehicles,
  ) {
    final questions = _sanityCheck(items);
    if (questions.isNotEmpty) {
      return RecommendationResult(
        summary: null,
        suitable: const [],
        rejected: const [],
        clarifications: questions,
      );
    }

    final summary = summarise(items);

    // Smallest first: by payload, then by volume.
    final sorted = List.of(vehicles)
      ..sort((a, b) {
        final byPayload = a.payloadKg.compareTo(b.payloadKg);
        return byPayload != 0 ? byPayload : a.volumeM3.compareTo(b.volumeM3);
      });

    final suitable = <VehicleCategory>[];
    final rejected = <VehicleRejection>[];
    for (final v in sorted) {
      final reason = _whyNotSuitable(v, items, summary);
      if (reason == null) {
        suitable.add(v);
      } else {
        rejected.add(VehicleRejection(v, reason));
      }
    }

    return RecommendationResult(
      summary: summary,
      suitable: suitable,
      rejected: rejected,
      clarifications: const [],
    );
  }

  CargoSummary summarise(List<CargoItem> items) {
    var weight = 0.0, volume = 0.0, longest = 0.0;
    var pieces = 0;
    for (final i in items) {
      weight += i.totalWeightKg;
      volume += i.totalVolumeM3;
      pieces += i.quantity;
      for (final d in [i.lengthM, i.widthM, i.heightM]) {
        if (d > longest) longest = d;
      }
    }
    return CargoSummary(
      totalWeightKg: weight,
      totalVolumeM3: volume,
      totalPieces: pieces,
      longestSideM: longest,
      needsClosedBody: items.any((i) => i.goodsType.needsClosedBody),
      hasUprightItems: items.any((i) => i.goodsType.keepUpright),
    );
  }

  /// Returns null if the vehicle is suitable, otherwise a short reason.
  String? _whyNotSuitable(
    VehicleCategory v,
    List<CargoItem> items,
    CargoSummary s,
  ) {
    if (s.totalWeightKg > v.payloadKg) {
      return 'Too heavy: ${_kg(s.totalWeightKg)} exceeds the '
          '${_kg(v.payloadKg)} permitted payload';
    }
    if (s.needsClosedBody && v.bodyType != VehicleBodyType.closed) {
      return 'Your goods need a closed, covered body';
    }
    for (final item in items) {
      if (!itemFits(item, v)) {
        return '"${item.name}" does not fit inside '
            '(${v.lengthM} × ${v.widthM} × ${v.heightM} m)';
      }
    }
    if (s.totalVolumeM3 > v.volumeM3 * packingEfficiency) {
      return 'Not enough space: needs ${s.totalVolumeM3.toStringAsFixed(1)} m³, '
          'usable space is ${(v.volumeM3 * packingEfficiency).toStringAsFixed(1)} m³';
    }
    final floorNeeded = items
        .where((i) => i.goodsType.keepUpright)
        .fold<double>(0, (sum, i) => sum + i.footprintM2Each * i.quantity);
    if (floorNeeded > v.floorAreaM2 * floorEfficiency) {
      return 'Not enough floor space for items that cannot be stacked';
    }
    return null;
  }

  /// Does a single item fit in the vehicle in at least one orientation?
  bool itemFits(CargoItem item, VehicleCategory v) {
    final l = item.lengthM, w = item.widthM, h = item.heightM;
    final orientations = item.goodsType.keepUpright
        ? [
            [l, w, h],
            [w, l, h],
          ]
        : [
            [l, w, h],
            [l, h, w],
            [w, l, h],
            [w, h, l],
            [h, l, w],
            [h, w, l],
          ];
    return orientations.any(
      (o) => o[0] <= v.lengthM && o[1] <= v.widthM && o[2] <= v.heightM,
    );
  }

  /// Spot obviously wrong input instead of guessing.
  List<String> _sanityCheck(List<CargoItem> items) {
    final q = <String>[];
    if (items.isEmpty) {
      q.add('Please add at least one item so we can choose a vehicle.');
      return q;
    }
    for (final i in items) {
      if (i.quantity <= 0 ||
          i.lengthM <= 0 ||
          i.widthM <= 0 ||
          i.heightM <= 0 ||
          i.weightKgEach <= 0) {
        q.add('"${i.name}": please enter quantity, all three dimensions and '
            'the weight.');
        continue;
      }
      final longest = [i.lengthM, i.widthM, i.heightM]
          .reduce((a, b) => a > b ? a : b);
      if (longest > 15) {
        q.add('"${i.name}" is ${longest.toStringAsFixed(1)} m long. Did you '
            'choose the right unit (for example cm instead of metre)?');
      }
      // Denser than solid steel (~7,850 kg/m³) is almost certainly a typo.
      final density = i.weightKgEach / i.volumeM3Each;
      if (density > 8000) {
        q.add('"${i.name}" weighs ${_kg(i.weightKgEach)} but is very small. '
            'Please check the weight unit (kg or tonne) and the dimensions.');
      }
    }
    return q;
  }

  /// A plain-language explanation for the recommended vehicle.
  String explain(VehicleCategory v, CargoSummary s) {
    final weightPct = (s.totalWeightKg / v.payloadKg * 100).round();
    final volumePct = (s.totalVolumeM3 / v.volumeM3 * 100).round();
    final parts = <String>[
      'Your goods weigh ${_kg(s.totalWeightKg)}, which is $weightPct% of the '
          '${_kg(v.payloadKg)} permitted payload.',
      'They take up about ${s.totalVolumeM3.toStringAsFixed(2)} m³ '
          '($volumePct% of the loading space), leaving room to load safely.',
      'Your longest item (${s.longestSideM.toStringAsFixed(2)} m) fits within '
          'the ${v.lengthM.toStringAsFixed(2)} m loading length.',
    ];
    if (s.needsClosedBody) {
      parts.add('A closed body is selected to protect your fragile, '
          'electronic or perishable goods.');
    }
    parts.add('It is the smallest vehicle that meets all these checks, so you '
        'do not pay for space you do not need.');
    return parts.join(' ');
  }

  static String _kg(double kg) => kg >= 1000
      ? '${(kg / 1000).toStringAsFixed(kg % 1000 == 0 ? 0 : 2)} tonne'
      : '${kg.toStringAsFixed(0)} kg';
}
