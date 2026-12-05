class GeocodeResult {
  const GeocodeResult({
    required this.latitude,
    required this.longitude,
    required this.displayName,
  });

  final double latitude;
  final double longitude;
  final String displayName;

  factory GeocodeResult.fromJson(Map<String, dynamic> json) {
    return GeocodeResult(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      displayName: json['display_name'] as String,
    );
  }
}
