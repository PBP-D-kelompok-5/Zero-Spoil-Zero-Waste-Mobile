import 'package:flutter/material.dart';

import '../models/pantry_choices.dart';

/// Tombol -/+ jumlah bahan. [onChanged] menerima perubahan (-1 atau +1);
/// tombol mati di batas 1 dan 9999, atau bila [onChanged] null.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.unitLabel,
    this.onChanged,
  });

  final int quantity;
  final String unitLabel;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final change = onChanged;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          key: const Key('dc-qty-minus'),
          tooltip: 'Kurangi jumlah',
          onPressed: change == null || quantity <= PantryChoices.minQuantity
              ? null
              : () => change(-1),
          icon: const Icon(Icons.remove),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 96),
          child: Text(
            '$quantity $unitLabel',
            key: const Key('dc-qty-value'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton.outlined(
          key: const Key('dc-qty-plus'),
          tooltip: 'Tambah jumlah',
          onPressed: change == null || quantity >= PantryChoices.maxQuantity
              ? null
              : () => change(1),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
