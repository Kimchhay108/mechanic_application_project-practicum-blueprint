import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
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
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const Text('Your trusted mechanics, close by.',
                style: TextStyle(fontSize: 13, color: MotoCareColors.slate)),
            const SizedBox(height: 16),
            if (_showDwellBanner && activeVehicle != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: MotoCareColors.navySoft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFC7D2FE)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CircleAvatar(
                      backgroundColor: Colors.white,
                      child: Icon(Icons.location_on_outlined,
                          color: MotoCareColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('At ជាង រិទ្ធ for 15 min',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14)),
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
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: const Text('Log Now'),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: () =>
                                    setState(() => _showDwellBanner = false),
                                child: const Text('Dismiss'),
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
            TextField(
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search garages',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: MotoCareColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: MotoCareColors.border),
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PinMechanicScreen()),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                side: const BorderSide(color: MotoCareColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('+ Pin My Mechanic · បន្ថែមជាង'),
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
                    child: Center(child: Text('No garages found')),
                  );
                }
                return Column(
                  children: filtered.map((g) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: MotoCareColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: MotoCareColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: MotoCareColors.background,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: MotoCareColors.border),
                            ),
                            child: const Icon(Icons.build_rounded,
                                color: MotoCareColors.primary),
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
                                      fontSize: 14),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: g.isUserPin
                                            ? MotoCareColors.navySoft
                                            : MotoCareColors.successBg,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        g.isUserPin ? 'My Pin' : 'Verified',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: g.isUserPin
                                              ? MotoCareColors.primary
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
                            IconButton(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Call ${g.phone}')),
                                );
                              },
                              icon: const Icon(Icons.phone_outlined,
                                  color: MotoCareColors.primary),
                            ),
                        ],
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
