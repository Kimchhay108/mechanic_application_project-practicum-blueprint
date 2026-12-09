import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/motocare_service.dart';

class AuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final UserModel? user;
  final String? errorMessage;

  const AuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.user,
    this.errorMessage,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    UserModel? user,
    String? errorMessage,
  }) =>
      AuthState(
        isAuthenticated: isAuthenticated ?? this.isAuthenticated,
        isLoading: isLoading ?? this.isLoading,
        user: user ?? this.user,
        errorMessage: errorMessage,
      );
}

class AuthNotifier extends StateNotifier<AuthState> {
  final MotoCareService _service;

  AuthNotifier(this._service) : super(const AuthState()) {
    _service.client.onUnauthorized = () {
      state = const AuthState(
        isAuthenticated: false,
        errorMessage: 'Session expired. Please sign in again.',
      );
    };
  }

  Future<void> checkSavedToken() async {
    final token = await _service.client.getToken();
    if (token != null && token.isNotEmpty) {
      state = state.copyWith(isAuthenticated: true);
    }
  }

  Future<bool> login(String phone, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final res = await _service.login(phone: phone, password: password);
      state = AuthState(
        isAuthenticated: true,
        isLoading: false,
        user: res.user,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> register({
    required String phone,
    required String password,
    required String fullName,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final res = await _service.register(
        phone: phone,
        password: password,
        fullName: fullName,
      );
      state = AuthState(
        isAuthenticated: true,
        isLoading: false,
        user: res.user,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> logout() async {
    await _service.client.clearToken();
    state = const AuthState(isAuthenticated: false);
  }
}

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final motoCareServiceProvider = Provider<MotoCareService>(
  (ref) => MotoCareService(ref.watch(apiClientProvider)),
);

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(ref.watch(motoCareServiceProvider)),
);

final selectedVehicleIndexProvider = StateProvider<int>((ref) => 0);

final vehiclesProvider = FutureProvider<List<VehicleItem>>((ref) async {
  final auth = ref.watch(authProvider);
  if (!auth.isAuthenticated) return [];
  return ref.watch(motoCareServiceProvider).fetchVehicles();
});

final vehicleModelsProvider =
    FutureProvider<List<VehicleModelOption>>((ref) async {
  return ref.watch(motoCareServiceProvider).fetchVehicleModels();
});

final remindersProvider =
    FutureProvider.family<List<ReminderRuleItem>, String>((ref, vehicleId) {
  return ref.watch(motoCareServiceProvider).fetchReminders(vehicleId);
});

final serviceLogsProvider =
    FutureProvider.family<List<ServiceLogItem>, String>((ref, vehicleId) {
  return ref.watch(motoCareServiceProvider).fetchServiceLogs(vehicleId);
});

final garagesProvider = FutureProvider<List<GarageItem>>((ref) async {
  final auth = ref.watch(authProvider);
  if (!auth.isAuthenticated) return [];
  return ref.watch(motoCareServiceProvider).fetchGarages();
});
