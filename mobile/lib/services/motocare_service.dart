import '../models/models.dart';
import 'api_client.dart';

class MotoCareService {
  final ApiClient client;

  MotoCareService(this.client);

  Future<({String token, UserModel user})> login({
    required String phone,
    required String password,
  }) async {
    final res = await client.request(
      'POST',
      '/auth/login',
      auth: false,
      body: {'phone': phone, 'password': password},
    ) as Map<String, dynamic>;
    final data = res['data'] as Map<String, dynamic>;
    final token = data['token'] as String;
    await client.saveToken(token);
    return (
      token: token,
      user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  Future<({String token, UserModel user})> register({
    required String phone,
    required String password,
    required String fullName,
    String languagePreference = 'km',
  }) async {
    final res = await client.request(
      'POST',
      '/auth/register',
      auth: false,
      body: {
        'phone': phone,
        'password': password,
        'full_name': fullName,
        'language_preference': languagePreference,
      },
    ) as Map<String, dynamic>;
    final data = res['data'] as Map<String, dynamic>;
    final token = data['token'] as String;
    await client.saveToken(token);
    return (
      token: token,
      user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  Future<List<VehicleModelOption>> fetchVehicleModels() async {
    final res = await client.request('GET', '/vehicle-models', auth: false)
        as Map<String, dynamic>;
    final list = res['data'] as List<dynamic>;
    return list
        .map((e) => VehicleModelOption.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<VehicleItem>> fetchVehicles() async {
    final res = await client.request('GET', '/vehicles') as Map<String, dynamic>;
    final list = res['data'] as List<dynamic>;
    return list
        .map((e) => VehicleItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> createVehicle({
    required String vehicleType,
    String? vehicleModelId,
    String? licensePlate,
    int? currentOdometer,
    String odometerUnit = 'km',
  }) async {
    await client.request(
      'POST',
      '/vehicles',
      body: {
        'vehicle_type': vehicleType,
        'vehicle_model_id': vehicleModelId,
        'license_plate': licensePlate,
        'current_odometer': currentOdometer,
        'odometer_unit': odometerUnit,
      },
    );
  }

  Future<void> updateOdometer({
    required String vehicleId,
    required int odometerKm,
  }) async {
    await client.request(
      'PATCH',
      '/vehicles/$vehicleId/odometer',
      body: {'odometer_km': odometerKm, 'source': 'manual'},
    );
  }

  Future<List<ReminderRuleItem>> fetchReminders(String vehicleId) async {
    final res = await client.request('GET', '/vehicles/$vehicleId/reminders')
        as Map<String, dynamic>;
    final list = res['data'] as List<dynamic>;
    return list
        .map((e) => ReminderRuleItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> logService({
    required String vehicleId,
    String? garageId,
    int? odometerKm,
    required int totalCostCents,
    String currency = 'USD',
    String? notes,
    required List<String> componentCodes,
  }) async {
    await client.request(
      'POST',
      '/vehicles/$vehicleId/services',
      body: {
        'garage_id': garageId,
        'odometer_km': odometerKm,
        'total_cost_cents': totalCostCents,
        'currency': currency,
        'notes': notes,
        'items': componentCodes
            .map((code) => {'component_code': code, 'cost_cents': totalCostCents})
            .toList(),
      },
    );
  }

  Future<List<ServiceLogItem>> fetchServiceLogs(String vehicleId) async {
    final res = await client.request('GET', '/vehicles/$vehicleId/services')
        as Map<String, dynamic>;
    final list = res['data'] as List<dynamic>;
    return list
        .map((e) => ServiceLogItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<GarageItem>> fetchGarages({
    double lat = 11.5682710,
    double lng = 104.8907320,
  }) async {
    final res = await client.request(
      'GET',
      '/garages?lat=$lat&lng=$lng',
    ) as Map<String, dynamic>;
    final list = res['data'] as List<dynamic>;
    return list
        .map((e) => GarageItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> pinGarage({
    required String name,
    String? phone,
    String? address,
    double latitude = 11.5682710,
    double longitude = 104.8907320,
  }) async {
    await client.request(
      'POST',
      '/garages',
      body: {
        'name': name,
        'phone': phone,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
      },
    );
  }
}
