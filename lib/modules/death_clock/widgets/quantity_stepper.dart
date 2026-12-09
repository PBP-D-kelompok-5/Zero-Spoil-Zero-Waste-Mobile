import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../models/pantry_choices.dart';

/// Tombol -/+ jumlah bahan dalam satu kotak bergaris (`dc-stepper` situs).
/// [onChanged] menerima perubahan (-1 atau +1); tombol mati di batas 1 dan
/// 9999, atau bila [onChanged] null. [keyPrefix] membedakan stepper di kartu
/// daftar dari stepper di halaman detail.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.unitLabel,
    this.onChanged,
    this.keyPrefix = 'dc-qty',
    this.compact = false,
  });

  final int quantity;
  final String unitLabel;
  final ValueChanged<int>? onChanged;
  final String keyPrefix;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final change = onChanged;
    final palette = PnPalette.of(context);
    final theme = Theme.of(context);
    final size = compact ? 36.0 : 44.0;
    final buttonStyle = IconButton.styleFrom(
      minimumSize: Size(size, size),
      maximumSize: Size(size, size),
      padding: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(),
    );
    return Container(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: palette.line, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: Key('$keyPrefix-minus'),
            tooltip: 'Kurangi jumlah',
            style: buttonStyle,
            iconSize: compact ? 18 : 20,
            onPressed: change == null || quantity <= PantryChoices.minQuantity ? null : () => change(-1),
            icon: const Icon(Icons.remove),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: compact ? 72 : 96),
            child: Text(
              '$quantity $unitLabel',
              key: Key('$keyPrefix-value'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(fontSize: compact ? 14 : 16),
            ),
          ),
          IconButton(
            key: Key('$keyPrefix-plus'),
            tooltip: 'Tambah jumlah',
            style: buttonStyle,
            iconSize: compact ? 18 : 20,
            onPressed: change == null || quantity >= PantryChoices.maxQuantity ? null : () => change(1),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}
