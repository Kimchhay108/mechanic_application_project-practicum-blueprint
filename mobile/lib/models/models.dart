class ApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;

  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
  });

  @override
  String toString() => message;
}

class UserModel {
  final String id;
  final String phone;
  final String fullName;
  final String role;
  final String languagePreference;

  const UserModel({
    required this.id,
    required this.phone,
    required this.fullName,
    required this.role,
    required this.languagePreference,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as String,
        phone: json['phone'] as String,
        fullName: json['full_name'] as String,
        role: (json['role'] as String?) ?? 'rider',
        languagePreference: (json['language_preference'] as String?) ?? 'km',
      );
}

class VehicleModelOption {
  final String id;
  final String vehicleType;
  final String make;
  final String model;

  const VehicleModelOption({
    required this.id,
    required this.vehicleType,
    required this.make,
    required this.model,
  });

  factory VehicleModelOption.fromJson(Map<String, dynamic> json) =>
      VehicleModelOption(
        id: json['id'] as String,
        vehicleType: json['vehicle_type'] as String,
        make: json['make'] as String,
        model: json['model'] as String,
      );

  String get displayName => '$make $model';
}

class VehicleItem {
  final String id;
  final String make;
  final String model;
  final String vehicleType;
  final String? licensePlate;
  final int? currentOdometer;
  final String odometerUnit;
  final String healthStatus;
  final int overdueCount;
  final int dueSoonCount;

  const VehicleItem({
    required this.id,
    required this.make,
    required this.model,
    required this.vehicleType,
    this.licensePlate,
    this.currentOdometer,
    required this.odometerUnit,
    required this.healthStatus,
    required this.overdueCount,
    required this.dueSoonCount,
  });

  factory VehicleItem.fromJson(Map<String, dynamic> json) {
    final modelObj = json['model'] as Map<String, dynamic>? ?? {};
    final healthObj = json['health_summary'] as Map<String, dynamic>? ?? {};
    return VehicleItem(
      id: json['id'] as String,
      make: (modelObj['make'] as String?) ?? 'Generic',
      model: (modelObj['model'] as String?) ?? 'Vehicle',
      vehicleType: (modelObj['vehicle_type'] as String?) ?? 'scooter',
      licensePlate: json['license_plate'] as String?,
      currentOdometer: json['current_odometer'] as int?,
      odometerUnit: (json['odometer_unit'] as String?) ?? 'km',
      healthStatus: (healthObj['status'] as String?) ?? 'upcoming',
      overdueCount: (healthObj['overdue_count'] as int?) ?? 0,
      dueSoonCount: (healthObj['due_soon_count'] as int?) ?? 0,
    );
  }

  String get title =>
      licensePlate != null && licensePlate!.isNotEmpty
          ? '$make $model · $licensePlate'
          : '$make $model';
}

class ReminderRuleItem {
  final String id;
  final String code;
  final String nameEn;
  final String nameKm;
  final int intervalKm;
  final int intervalDays;
  final String status;
  final int? remainingKm;
  final int remainingDays;
  final double wearRatio;

  const ReminderRuleItem({
    required this.id,
    required this.code,
    required this.nameEn,
    required this.nameKm,
    required this.intervalKm,
    required this.intervalDays,
    required this.status,
    this.remainingKm,
    required this.remainingDays,
    required this.wearRatio,
  });

  factory ReminderRuleItem.fromJson(Map<String, dynamic> json) {
    final comp = json['component'] as Map<String, dynamic>? ?? {};
    return ReminderRuleItem(
      id: json['id'] as String,
      code: (comp['code'] as String?) ?? '',
      nameEn: (comp['name_en'] as String?) ?? '',
      nameKm: (comp['name_km'] as String?) ?? '',
      intervalKm: (json['interval_km'] as int?) ?? 1500,
      intervalDays: (json['interval_days'] as int?) ?? 90,
      status: (json['status'] as String?) ?? 'upcoming',
      remainingKm: json['remaining_km'] as int?,
      remainingDays: (json['remaining_days'] as int?) ?? 0,
      wearRatio: ((json['wear_ratio'] as num?) ?? 0).toDouble(),
    );
  }
}

class GarageItem {
  final String id;
  final String name;
  final String? phone;
  final String? address;
  final double latitude;
  final double longitude;
  final bool isVerified;
  final bool isUserPin;
  final int radiusMeters;

  const GarageItem({
    required this.id,
    required this.name,
    this.phone,
    this.address,
    required this.latitude,
    required this.longitude,
    required this.isVerified,
    required this.isUserPin,
    required this.radiusMeters,
  });

  factory GarageItem.fromJson(Map<String, dynamic> json) {
    final fence = json['geofence'] as Map<String, dynamic>?;
    return GarageItem(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String?,
      address: json['address'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      isVerified: (json['is_verified'] as bool?) ?? false,
      isUserPin: (json['is_user_pin'] as bool?) ?? false,
      radiusMeters: (fence?['radius_meters'] as int?) ?? 50,
    );
  }
}

class ServiceLogItem {
  final String id;
  final String serviceDate;
  final int? odometerKm;
  final int totalCostCents;
  final String currency;
  final String? garageName;
  final List<Map<String, dynamic>> items;

  const ServiceLogItem({
    required this.id,
    required this.serviceDate,
    this.odometerKm,
    required this.totalCostCents,
    required this.currency,
    this.garageName,
    required this.items,
  });

  factory ServiceLogItem.fromJson(Map<String, dynamic> json) => ServiceLogItem(
        id: json['id'] as String,
        serviceDate: json['service_date'] as String,
        odometerKm: json['odometer_km'] as int?,
        totalCostCents: (json['total_cost_cents'] as int?) ?? 0,
        currency: (json['currency'] as String?) ?? 'USD',
        garageName: json['garage_name'] as String?,
        items: (json['items'] as List<dynamic>? ?? [])
            .map((e) => e as Map<String, dynamic>)
            .toList(),
      );
}
