import 'food_listing.dart';

class FoodListingDraft {
  FoodListingDraft({
    this.foodName = '',
    this.description = '',
    this.pickupLocation = '',
    DateTime? pickupTime,
    this.pickupNotes = '',
    this.latitude,
    this.longitude,
  }) : pickupTime = pickupTime ?? _defaultPickupTime();

  factory FoodListingDraft.fromListing(FoodListing listing) => FoodListingDraft(
    foodName: listing.foodName,
    description: listing.description,
    pickupLocation: listing.pickupLocation,
    pickupTime: listing.pickupTime.toLocal(),
    pickupNotes: listing.pickupNotes,
    latitude: listing.latitude,
    longitude: listing.longitude,
  );

  String foodName;
  String description;
  String pickupLocation;
  DateTime pickupTime;
  String pickupNotes;
  double? latitude;
  double? longitude;

  Map<String, dynamic> toJson() => {
    'food_name': foodName.trim(),
    'description': description.trim(),
    'pickup_location': pickupLocation.trim(),
    'pickup_time': pickupTime.toUtc().toIso8601String(),
    'pickup_notes': pickupNotes.trim(),
    'latitude': latitude,
    'longitude': longitude,
  };

  static DateTime _defaultPickupTime() {
    final target = DateTime.now().add(const Duration(hours: 2));
    return DateTime(
      target.year,
      target.month,
      target.day,
      target.hour,
      target.minute,
    );
  }
}
