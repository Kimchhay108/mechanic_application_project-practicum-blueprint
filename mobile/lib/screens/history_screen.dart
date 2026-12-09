import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicles = ref.watch(vehiclesProvider).valueOrNull ?? [];
    final selectedIdx = ref.watch(selectedVehicleIndexProvider);
    final activeVehicle = vehicles.isNotEmpty
        ? vehicles[selectedIdx < vehicles.length ? selectedIdx : 0]
        : null;

    if (activeVehicle == null) {
      return const Scaffold(
        body: Center(child: Text('Add a vehicle to view service history.')),
      );
    }

    final logsAsync = ref.watch(serviceLogsProvider(activeVehicle.id));

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Service history',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const Text("Your vehicle's maintenance passport.",
                style: TextStyle(fontSize: 13, color: MotoCareColors.slate)),
            const SizedBox(height: 16),
            logsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Failed to load history: $e'),
              data: (logs) {
                final totalCents = logs.fold<int>(
                    0, (sum, l) => sum + (l.currency == 'USD' ? l.totalCostCents : 0));
                final totalUsd = (totalCents / 100).toStringAsFixed(2);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: MotoCareColors.primary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('LIFETIME CARE',
                                      style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFFBFDBFE))),
                                  const SizedBox(height: 4),
                                  Text('\$$totalUsd',
                                      style: const TextStyle(
                                          fontSize: 28,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white)),
                                  Text(
                                      'total spent · ${logs.length} service(s)',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFFDBEAFE))),
                                ],
                              ),
                              const CircleAvatar(
                                backgroundColor: Color(0xFF2E4DA7),
                                child: Icon(Icons.description_outlined,
                                    color: Colors.white),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(logs.isEmpty
                                        ? 'No service logs found.'
                                        : 'PDF Vehicle Passport ready (${logs.length} logs).'),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: MotoCareColors.primary,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              child: const Text('Export PDF Passport  ↗',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text('Service timeline',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    if (logs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text('No service logs yet.'),
                        ),
                      )
                    else
                      ...logs.map((log) {
                        final firstItem =
                            log.items.isNotEmpty ? log.items.first : null;
                        final kmTag =
                            (firstItem?['name_km'] as String?) ?? 'សេវាកម្ម';
                        final enName =
                            (firstItem?['name_en'] as String?) ?? 'Service';
                        final costStr = log.currency == 'USD'
                            ? '\$${(log.totalCostCents / 100).toStringAsFixed(2)}'
                            : '${log.totalCostCents} ៛';

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: MotoCareColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: MotoCareColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: MotoCareColors.navySoft,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(kmTag,
                                        style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: MotoCareColors.primary)),
                                  ),
                                  Text(costStr,
                                      style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(enName,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${log.serviceDate} · ${log.garageName ?? 'Roadside mechanic'}',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: MotoCareColors.slate),
                                  ),
                                  Text(
                                    log.odometerKm != null
                                        ? '${log.odometerKm} km'
                                        : 'Time-based',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: MotoCareColors.slate),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
