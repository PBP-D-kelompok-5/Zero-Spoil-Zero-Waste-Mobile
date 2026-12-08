import 'package:flutter/material.dart';

import '../../../widgets/pn/pn_widgets.dart';

/// Label status bergaya cap kedaluwarsa (FLATLINING, CRITICAL, ...): garis
/// ganda dan miring seperti di situs. Dipakai di kartu dan halaman detail.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => PnStamp(label: label, color: color);
}
