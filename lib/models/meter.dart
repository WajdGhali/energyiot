class Meter {
  final String id;
  final String region;
  final String address;
  final String status;
  final double latitude;
  final double longitude;

  Meter({
    required this.id,
    required this.region,
    required this.address,
    required this.status,
    required this.latitude,
    required this.longitude,
  });

  factory Meter.fromMap(String id, Map<String, dynamic> data) {
    return Meter(
      id: id,
      region: data['region'] ?? '',
      address: data['address'] ?? '',
      status: data['status'] ?? '',
      latitude: (data['latitude'] ?? 0).toDouble(),
      longitude: (data['longitude'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'region': region,
      'address': address,
      'status': status,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}