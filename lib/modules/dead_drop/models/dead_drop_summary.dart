class DeadDropSummary {
  const DeadDropSummary({
    required this.available,
    required this.reserved,
    required this.claimed,
  });

  final int available;
  final int reserved;
  final int claimed;

  int countFor(String status) => switch (status) {
    'available' => available,
    'reserved' => reserved,
    'claimed' => claimed,
    _ => 0,
  };

  factory DeadDropSummary.fromJson(Map<String, dynamic> json) {
    final counts = json['counts'];
    if (counts is! Map<String, dynamic>) {
      throw const FormatException('Expected a counts map in summary.');
    }

    return DeadDropSummary(
      available: (counts['available'] as num?)?.toInt() ?? 0,
      reserved: (counts['reserved'] as num?)?.toInt() ?? 0,
      claimed: (counts['claimed'] as num?)?.toInt() ?? 0,
    );
  }
}
