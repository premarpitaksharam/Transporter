import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/cargo_item.dart';
import '../../../data/models/enums.dart';
import '../../../widgets/common_widgets.dart';

/// Add or edit one cargo item. Returns the [CargoItem] when saved.
class CargoItemFormScreen extends StatefulWidget {
  const CargoItemFormScreen({super.key, this.initial});

  /// When editing, the item to start from.
  final CargoItem? initial;

  @override
  State<CargoItemFormScreen> createState() => _CargoItemFormScreenState();
}

class _CargoItemFormScreenState extends State<CargoItemFormScreen> {
  static const _maxPhotos = 4;

  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _category = TextEditingController(text: widget.initial?.category);
  late final _length = TextEditingController(text: _num(widget.initial?.length));
  late final _width = TextEditingController(text: _num(widget.initial?.width));
  late final _height = TextEditingController(text: _num(widget.initial?.height));
  late final _weight =
      TextEditingController(text: _num(widget.initial?.weightPerItem));

  late GoodsType _goodsType = widget.initial?.goodsType ?? GoodsType.general;
  late int _quantity = widget.initial?.quantity ?? 1;
  late LengthUnit _lengthUnit = widget.initial?.lengthUnit ?? LengthUnit.cm;
  late WeightUnit _weightUnit = widget.initial?.weightUnit ?? WeightUnit.kg;
  late final List<String> _photos = List.of(widget.initial?.photoPaths ?? []);

  static String? _num(double? v) {
    if (v == null) return null;
    return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
  }

  @override
  void initState() {
    super.initState();
    // Rebuild the live summary while the user types.
    for (final c in [_length, _width, _height, _weight]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _category, _length, _width, _height, _weight]) {
      c.dispose();
    }
    super.dispose();
  }

  CargoItem? _buildItem() {
    final l = double.tryParse(_length.text.trim());
    final w = double.tryParse(_width.text.trim());
    final h = double.tryParse(_height.text.trim());
    final kg = double.tryParse(_weight.text.trim());
    if (l == null || w == null || h == null || kg == null) return null;
    return CargoItem(
      id: widget.initial?.id ?? IdGenerator.uuid(),
      name: _name.text.trim().isEmpty ? 'Item' : _name.text.trim(),
      category: _category.text.trim(),
      goodsType: _goodsType,
      quantity: _quantity,
      length: l,
      width: w,
      height: h,
      lengthUnit: _lengthUnit,
      weightPerItem: kg,
      weightUnit: _weightUnit,
      photoPaths: List.of(_photos),
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_buildItem());
  }

  Future<void> _addPhoto(ImageSource source) async {
    try {
      // image_picker opens the real camera / gallery on Android and iOS.
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (file != null) setState(() => _photos.add(file.path));
    } on PlatformException catch (e) {
      if (mounted) {
        showMessage(
          context,
          'Could not open ${source == ImageSource.camera ? 'camera' : 'gallery'}: '
          '${e.message ?? e.code}',
          error: true,
        );
      }
    }
  }

  void _choosePhotoSource() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.pop(ctx);
                _addPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _addPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = _buildItem();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initial == null ? 'Add item' : 'Edit item'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Product / goods name',
                hintText: 'e.g. Cardboard cartons, Sofa, Cement bags',
              ),
              validator: (v) => Validators.required(v, field: 'Goods name'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _category,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Product category',
                hintText: 'e.g. Household, Textiles, Auto parts',
              ),
              validator: (v) => Validators.required(v, field: 'Category'),
            ),
            const SizedBox(height: 20),
            const SectionTitle('Type of goods'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final g in GoodsType.values)
                  ChoiceChip(
                    label: Text(g.label),
                    selected: _goodsType == g,
                    onSelected: (_) => setState(() => _goodsType = g),
                  ),
              ],
            ),
            if (_goodsType.keepUpright || _goodsType.needsClosedBody) ...[
              const SizedBox(height: 10),
              Text(
                [
                  if (_goodsType.keepUpright) 'Kept upright, not stacked',
                  if (_goodsType.needsClosedBody) 'Needs a closed vehicle',
                  if (_goodsType.needsSpecialHandling) 'Special handling charge applies',
                ].join(' · '),
                style: const TextStyle(fontSize: 12.5, color: AppColors.info),
              ),
            ],
            const SizedBox(height: 20),
            const SectionTitle('Number of items'),
            _QuantityStepper(
              value: _quantity,
              onChanged: (v) => setState(() => _quantity = v),
            ),
            const SizedBox(height: 20),
            SectionTitle(
              'Size of ONE item',
              trailing: _UnitToggle<LengthUnit>(
                values: LengthUnit.values,
                selected: _lengthUnit,
                label: (u) => u.label,
                onChanged: (u) => setState(() => _lengthUnit = u),
              ),
            ),
            Row(
              children: [
                Expanded(child: _numberField(_length, 'Length')),
                const SizedBox(width: 10),
                Expanded(child: _numberField(_width, 'Width')),
                const SizedBox(width: 10),
                Expanded(child: _numberField(_height, 'Height')),
              ],
            ),
            const SizedBox(height: 20),
            SectionTitle(
              'Weight of ONE item',
              trailing: _UnitToggle<WeightUnit>(
                values: WeightUnit.values,
                selected: _weightUnit,
                label: (u) => u.label,
                onChanged: (u) => setState(() => _weightUnit = u),
              ),
            ),
            _numberField(_weight, 'Weight'),
            if (preview != null) ...[
              const SizedBox(height: 12),
              Text(
                'Total for $_quantity: ${Formatters.weightKg(preview.totalWeightKg)} · '
                '${preview.totalVolumeM3.toStringAsFixed(3)} m³',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
            const SizedBox(height: 24),
            const SectionTitle('Photos (optional)'),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < _photos.length; i++)
                  _PhotoThumb(
                    path: _photos[i],
                    onRemove: () => setState(() => _photos.removeAt(i)),
                  ),
                if (_photos.length < _maxPhotos)
                  InkWell(
                    onTap: _choosePhotoSource,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border, width: 1.5),
                        color: AppColors.surface,
                      ),
                      child: const Icon(Icons.add_a_photo_outlined,
                          color: AppColors.textSecondary),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Photos of your goods stay on this phone for now and are not '
              'sent to the transporter.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: PrimaryButton(label: 'Save item', onPressed: _save),
      ),
    );
  }

  Widget _numberField(TextEditingController c, String label) => TextFormField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,3}')),
        ],
        decoration: InputDecoration(labelText: label),
        validator: (v) => Validators.positiveNumber(v, field: label),
      );
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton.filledTonal(
          onPressed: value > 1 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove),
          iconSize: 24,
        ),
        SizedBox(
          width: 64,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.filledTonal(
          onPressed: value < 9999 ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add),
          iconSize: 24,
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: () async {
            final entered = await _askQuantity(context, value);
            if (entered != null) onChanged(entered);
          },
          child: const Text('Type number'),
        ),
      ],
    );
  }

  Future<int?> _askQuantity(BuildContext context, int current) {
    final controller = TextEditingController(text: '$current');
    return showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Number of items'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final n = int.tryParse(controller.text);
              Navigator.pop(ctx, n != null && n > 0 && n < 10000 ? n : null);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

/// Compact unit selector, e.g. [cm | m | inch | ft].
class _UnitToggle<T> extends StatelessWidget {
  const _UnitToggle({
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<T>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        selectedBackgroundColor: AppColors.navy,
        selectedForegroundColor: Colors.white,
      ),
      segments: [
        for (final v in values) ButtonSegment(value: v, label: Text(label(v))),
      ],
      selected: {selected},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({required this.path, required this.onRemove});
  final String path;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(File(path), width: 76, height: 76, fit: BoxFit.cover),
        ),
        Positioned(
          top: -8,
          right: -8,
          child: InkWell(
            onTap: onRemove,
            child: const CircleAvatar(
              radius: 12,
              backgroundColor: AppColors.error,
              child: Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}
