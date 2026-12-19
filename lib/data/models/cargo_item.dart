import 'enums.dart';

/// One line of cargo, e.g. "10 × cardboard boxes, 60×40×40 cm, 12 kg each".
///
/// The customer can type in any unit; the getters below always convert to
/// metres and kilograms so the recommendation engine works in one unit system.
class CargoItem {
  const CargoItem({
    required this.id,
    required this.name,
    required this.category,
    required this.goodsType,
    required this.quantity,
    required this.length,
    required this.width,
    required this.height,
    required this.lengthUnit,
    required this.weightPerItem,
    required this.weightUnit,
    this.photoPaths = const [],
  });

  final String id;
  final String name;

  /// Free-text product category, e.g. "Household", "Steel pipes".
  final String category;
  final GoodsType goodsType;
  final int quantity;

  // Dimensions of ONE item, in [lengthUnit].
  final double length;
  final double width;
  final double height;
  final LengthUnit lengthUnit;

  /// Weight of ONE item, in [weightUnit].
  final double weightPerItem;
  final WeightUnit weightUnit;

  /// Local file paths of optional photos. (Uploaded to storage in Phase 2.)
  final List<String> photoPaths;

  double get lengthM => length * lengthUnit.toMetres;
  double get widthM => width * lengthUnit.toMetres;
  double get heightM => height * lengthUnit.toMetres;

  double get weightKgEach => weightPerItem * weightUnit.toKg;
  double get totalWeightKg => weightKgEach * quantity;

  double get volumeM3Each => lengthM * widthM * heightM;
  double get totalVolumeM3 => volumeM3Each * quantity;

  /// Smallest floor area one item can occupy (used for non-stackable goods).
  double get footprintM2Each {
    if (goodsType.keepUpright) return lengthM * widthM;
    final dims = [lengthM, widthM, heightM]..sort();
    return dims[0] * dims[1];
  }

  String get dimensionsText =>
      '${_n(length)} × ${_n(width)} × ${_n(height)} ${lengthUnit.label}';

  String get weightText => '${_n(weightPerItem)} ${weightUnit.label} each';

  static String _n(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  CargoItem copyWith({List<String>? photoPaths}) => CargoItem(
        id: id,
        name: name,
        category: category,
        goodsType: goodsType,
        quantity: quantity,
        length: length,
        width: width,
        height: height,
        lengthUnit: lengthUnit,
        weightPerItem: weightPerItem,
        weightUnit: weightUnit,
        photoPaths: photoPaths ?? this.photoPaths,
      );
}
