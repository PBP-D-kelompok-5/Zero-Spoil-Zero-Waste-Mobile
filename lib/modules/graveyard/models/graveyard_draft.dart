import 'graveyard_choices.dart';
import 'graveyard_item.dart';

/// Payload input untuk membuat (`POST /api/graveyard/items/`) atau mengubah
/// (`PUT /api/graveyard/items/<id>/`) catatan bahan makanan di Graveyard.
class GraveyardItemDraft {
  GraveyardItemDraft({
    this.name = '',
    this.category = 'OTHER',
    this.reason = 'EXPIRED',
    this.quantity = 1,
    this.unit = 'pcs',
    this.weightG = 0.0,
    this.estimatedLoss = 0.0,
    DateTime? disposedAt,
    this.expiryDate,
    this.notes = '',
  }) : disposedAt = disposedAt ?? graveyardDateOnly(DateTime.now());

  factory GraveyardItemDraft.fromItem(GraveyardItem item) => GraveyardItemDraft(
        name: item.name,
        category: item.category,
        reason: item.reason,
        quantity: item.quantity,
        unit: item.unit,
        weightG: item.weightG,
        estimatedLoss: item.estimatedLoss,
        disposedAt:
            parseIsoDate(item.disposedAt) ?? graveyardDateOnly(DateTime.now()),
        expiryDate: parseIsoDate(item.expiryDate),
        notes: item.notes,
      );

  String name;
  String category;
  String reason;
  int quantity;
  String unit;
  double weightG;
  double estimatedLoss;
  DateTime disposedAt;
  DateTime? expiryDate;
  String notes;

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'category': category,
        'reason': reason,
        'notes': notes.trim(),
        'expiry_date': expiryDate == null ? null : formatIsoDate(expiryDate!),
        'disposed_at': formatIsoDate(disposedAt),
        'quantity': quantity,
        'unit': unit,
        'weight_g': weightG,
        'estimated_loss': estimatedLoss,
      };
}

/// Payload untuk memindahkan bahan aktif dari Death Clock ke Graveyard
/// (`POST /api/graveyard/move/<pantry_item_id>/`).
class GraveyardMoveDraft {
  GraveyardMoveDraft({
    this.reason = 'EXPIRED',
    this.estimatedLoss = 0.0,
    this.weightG = 0.0,
    DateTime? disposedAt,
    this.notes,
  }) : disposedAt = disposedAt ?? graveyardDateOnly(DateTime.now());

  String reason;
  double estimatedLoss;
  double weightG;
  DateTime disposedAt;
  String? notes;

  Map<String, dynamic> toJson() {
    final payload = <String, dynamic>{
      'reason': reason,
      'estimated_loss': estimatedLoss,
      'weight_g': weightG,
      'disposed_at': formatIsoDate(disposedAt),
    };
    if (notes != null) {
      payload['notes'] = notes!.trim();
    }
    return payload;
  }
}
