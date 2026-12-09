import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../models/food_listing.dart';
import 'dead_drop_ui.dart';

class DeadDropListingCard extends StatelessWidget {
  const DeadDropListingCard({
    super.key,
    required this.listing,
    required this.onTap,
  });

  final FoodListing listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final accent = deadDropStatusColor(palette, listing.status);
    final eyebrow = deadDropStatusEyebrow(listing.status);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: accent, width: 1.5),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          eyebrow,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.muted,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          listing.foodName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  DeadDropStatusBadge(
                    status: listing.status,
                    fallbackLabel: listing.statusLabel,
                  ),
                ],
              ),
              if (listing.status == 'available' &&
                  listing.description.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  listing.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Divider(
                height: 1,
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
              ),
              const SizedBox(height: 10),
              _CardMetaRow(
                icon: Icons.location_on_outlined,
                text: listing.pickupLocation,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 6),
              _CardMetaRow(
                icon: Icons.schedule,
                text: formatDeadDropDateTime(listing.pickupTime),
                color: palette.muted,
              ),
              const SizedBox(height: 6),
              if (listing.status == 'reserved')
                _CardMetaRow(
                  icon: Icons.bookmark_added_outlined,
                  text: 'Direservasi oleh ${listing.reservedBy ?? '-'}',
                  color: palette.ember,
                  fontWeight: FontWeight.w600,
                )
              else if (listing.status == 'claimed')
                _CardMetaRow(
                  icon: Icons.check_circle_outline,
                  text: listing.claimedAt != null
                      ? 'Selesai pada ${formatDeadDropDateTime(listing.claimedAt!)}'
                      : 'Selesai dibagikan',
                  color: palette.hex,
                  fontWeight: FontWeight.w600,
                )
              else
                _CardMetaRow(
                  icon: Icons.person_outline,
                  text: 'Dibagikan oleh ${listing.owner}',
                  color: palette.muted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardMetaRow extends StatelessWidget {
  const _CardMetaRow({
    required this.icon,
    required this.text,
    required this.color,
    this.fontWeight,
  });

  final IconData icon;
  final String text;
  final Color color;
  final FontWeight? fontWeight;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: fontWeight,
            ),
          ),
        ),
      ],
    );
  }
}
