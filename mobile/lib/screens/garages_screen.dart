import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../widgets/motocare_map_view.dart';
import 'log_service_sheet.dart';
import 'pin_mechanic_screen.dart';

class GaragesScreen extends ConsumerStatefulWidget {
  const GaragesScreen({super.key});

  @override
  ConsumerState<GaragesScreen> createState() => _GaragesScreenState();
}

class _GaragesScreenState extends ConsumerState<GaragesScreen> {
  String _search = '';
  bool _showDwellBanner = true;
  bool _showMap = false;
  double _focusLat = 11.5682710;
  double _focusLng = 104.8907320;

  @override
  Widget build(BuildContext context) {
    final garagesAsync = ref.watch(garagesProvider);
    final vehicles = ref.watch(vehiclesProvider).valueOrNull ?? [];
    final selectedIdx = ref.watch(selectedVehicleIndexProvider);
    final activeVehicle = vehicles.isNotEmpty
        ? vehicles[selectedIdx < vehicles.length ? selectedIdx : 0]
        : null;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Garages',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: MotoCareColors.ink)),
            const Text('Your trusted mechanics, close by.',
                style: TextStyle(fontSize: 13, color: MotoCareColors.slate)),
            const SizedBox(height: 16),
            if (_showDwellBanner && activeVehicle != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: MotoCareColors.primarySoft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: MotoCareColors.primary),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CircleAvatar(
                      backgroundColor: MotoCareColors.inputBg,
                      child: Icon(Icons.location_on_outlined,
                          color: MotoCareColors.primaryHighlight),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('At ជាង រិទ្ធ for 15 min',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: MotoCareColors.ink)),
                          const Text('Are you getting a service?',
                              style: TextStyle(
                                  fontSize: 12, color: MotoCareColors.slate)),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              ElevatedButton(
                                onPressed: () => showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  builder: (_) => LogServiceSheet(
                                    vehicleId: activeVehicle.id,
                                    initialOdometer:
                                        activeVehicle.currentOdometer,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: MotoCareColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: const Text('Log Now'),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: () =>
                                    setState(() => _showDwellBanner = false),
                                child: const Text('Dismiss',
                                    style:
                                        TextStyle(color: MotoCareColors.slate)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v.toLowerCase()),
                    decoration: const InputDecoration(
                      hintText: 'Search garages',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                InkWell(
                  onTap: () => setState(() => _showMap = !_showMap),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: _showMap
                          ? MotoCareColors.primarySoft
                          : MotoCareColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _showMap
                            ? MotoCareColors.primary
                            : MotoCareColors.border,
                      ),
                    ),
                    child: Icon(
                      _showMap ? Icons.list_rounded : Icons.map_outlined,
                      color: MotoCareColors.primaryHighlight,
                    ),
                  ),
                ),
              ],
            ),
            if (_showMap) ...[
              const SizedBox(height: 12),
              MotoCareMapView(
                latitude: _focusLat,
                longitude: _focusLng,
                height: 260,
                garages: garagesAsync.valueOrNull ?? [],
                showGeofence: false,
              ),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PinMechanicScreen()),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: MotoCareColors.surface,
                foregroundColor: MotoCareColors.primaryHighlight,
                side: const BorderSide(color: MotoCareColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text(
                '+ Pin My Mechanic · បន្ថែមជាង',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 18),
            garagesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Failed to load garages: $e'),
              data: (garages) {
                final filtered = garages
                    .where((g) => g.name.toLowerCase().contains(_search))
                    .toList();
                if (filtered.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No garages found',
                        style: TextStyle(color: MotoCareColors.slate),
                      ),
                    ),
                  );
                }
                return Column(
                  children: filtered.map((g) {
                    return InkWell(
                      onTap: () => setState(() {
                        _showMap = true;
                        _focusLat = g.latitude;
                        _focusLng = g.longitude;
                      }),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: MotoCareColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: MotoCareColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: MotoCareColors.inputBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: MotoCareColors.border),
                            ),
                            child: const Icon(Icons.build_rounded,
                                size: 20,
                                color: MotoCareColors.primaryHighlight),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  g.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: MotoCareColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: g.isUserPin
                                            ? MotoCareColors.primarySoft
                                            : MotoCareColors.successBg,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        g.isUserPin ? 'My Pin' : 'Verified',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: g.isUserPin
                                              ? MotoCareColors.primaryHighlight
                                              : MotoCareColors.successText,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${g.radiusMeters}m geofence',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: MotoCareColors.slate),
                                    ),
                                  ],
                                ),
                                if (g.address != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    g.address!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: MotoCareColors.slate),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (g.phone != null)
                            InkWell(
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Call ${g.phone}')),
                                );
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: const BoxDecoration(
                                  color: MotoCareColors.primarySoft,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.phone_outlined,
                                  size: 18,
                                  color: MotoCareColors.primaryHighlight,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
