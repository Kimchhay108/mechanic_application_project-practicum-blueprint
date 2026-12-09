import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../providers/app_providers.dart';
import 'add_vehicle_screen.dart';
import 'log_service_sheet.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _showUpdateOdometerDialog(
    BuildContext context,
    WidgetRef ref,
    VehicleItem vehicle,
  ) async {
    final ctrl = TextEditingController(
      text: vehicle.currentOdometer != null ? '${vehicle.currentOdometer}' : '',
    );
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Odometer'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Current reading (${vehicle.odometerUnit})',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final km = int.tryParse(ctrl.text.trim());
              if (km == null || km < 0) return;
              try {
                await ref
                    .read(motoCareServiceProvider)
                    .updateOdometer(vehicleId: vehicle.id, odometerKm: km);
                ref.invalidate(vehiclesProvider);
                ref.invalidate(remindersProvider(vehicle.id));
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehiclesAsync = ref.watch(vehiclesProvider);
    final selectedIdx = ref.watch(selectedVehicleIndexProvider);
    final user = ref.watch(authProvider).user;

    return Scaffold(
      body: SafeArea(
        child: vehiclesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(err.toString(), textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => ref.invalidate(vehiclesProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (vehicles) {
            if (vehicles.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.two_wheeler_rounded,
                          size: 56, color: MotoCareColors.primary),
                      const SizedBox(height: 12),
                      const Text(
                        'No vehicles yet',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Add your first scooter, motorcycle, or car to start tracking.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: MotoCareColors.slate),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const AddVehicleScreen()),
                        ),
                        child: const Text('+ Add Vehicle'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final safeIdx = selectedIdx < vehicles.length ? selectedIdx : 0;
            final currentVehicle = vehicles[safeIdx];
            final remindersAsync =
                ref.watch(remindersProvider(currentVehicle.id));

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(vehiclesProvider);
                ref.invalidate(remindersProvider(currentVehicle.id));
              },
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: MotoCareColors.surface,
                            borderRadius: BorderRadius.circular(21),
                            border: Border.all(color: MotoCareColors.border),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              value: safeIdx,
                              isExpanded: true,
                              items: [
                                for (var i = 0; i < vehicles.length; i++)
                                  DropdownMenuItem(
                                    value: i,
                                    child: Text(
                                      vehicles[i].title,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                              ],
                              onChanged: (idx) {
                                if (idx != null) {
                                  ref
                                      .read(selectedVehicleIndexProvider.notifier)
                                      .state = idx;
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const AddVehicleScreen()),
                        ),
                        style: OutlinedButton.styleFrom(
                          shape: const StadiumBorder(),
                          backgroundColor: MotoCareColors.surface,
                        ),
                        child: const Text('+ Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'សួស្តី, ${user?.fullName ?? 'Rider'}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: MotoCareColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    currentVehicle.overdueCount > 0
                        ? '${currentVehicle.overdueCount} item(s) need attention today'
                        : 'All maintenance items are in good shape',
                    style: const TextStyle(
                        fontSize: 13, color: MotoCareColors.slate),
                  ),
                  const SizedBox(height: 16),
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
                                const Text(
                                  'CURRENT ODOMETER',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFBFDBFE),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  currentVehicle.currentOdometer != null
                                      ? '${currentVehicle.currentOdometer} ${currentVehicle.odometerUnit}'
                                      : 'Time-based mode',
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            OutlinedButton(
                              onPressed: () => _showUpdateOdometerDialog(
                                  context, ref, currentVehicle),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Color(0xFF60A5FA)),
                                shape: const StadiumBorder(),
                              ),
                              child: Text('Update ${currentVehicle.odometerUnit}'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Vehicle Health Status',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFFDBEAFE),
                          ),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: currentVehicle.overdueCount > 0 ? 0.67 : 0.95,
                            minHeight: 6,
                            backgroundColor: const Color(0xFF172554),
                            valueColor: const AlwaysStoppedAnimation(
                                MotoCareColors.successBar),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Maintenance',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      remindersAsync.maybeWhen(
                        data: (r) => Text(
                          '${r.length} items',
                          style: const TextStyle(
                              fontSize: 12, color: MotoCareColors.slate),
                        ),
                        orElse: () => const SizedBox.shrink(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  remindersAsync.when(
                    loading: () => const Center(
                        child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    )),
                    error: (e, _) => Text('Error loading reminders: $e'),
                    data: (rules) => Column(
                      children: rules
                          .map((r) => _ReminderCard(
                                rule: r,
                                unit: currentVehicle.odometerUnit,
                                onMarkDone: () => showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  builder: (_) => LogServiceSheet(
                                    vehicleId: currentVehicle.id,
                                    initialComponentCode: r.code,
                                    initialOdometer:
                                        currentVehicle.currentOdometer,
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButton: vehiclesAsync.maybeWhen(
        data: (vehicles) {
          if (vehicles.isEmpty) return null;
          final safeIdx = selectedIdx < vehicles.length ? selectedIdx : 0;
          final v = vehicles[safeIdx];
          return FloatingActionButton.extended(
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => LogServiceSheet(
                vehicleId: v.id,
                initialOdometer: v.currentOdometer,
              ),
            ),
            backgroundColor: MotoCareColors.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Log Service'),
          );
        },
        orElse: () => null,
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final ReminderRuleItem rule;
  final String unit;
  final VoidCallback onMarkDone;

  const _ReminderCard({
    required this.rule,
    required this.unit,
    required this.onMarkDone,
  });

  @override
  Widget build(BuildContext context) {
    final isOverdue = rule.status == 'overdue';
    final isDueSoon = rule.status == 'due_soon';

    final bg = isOverdue
        ? MotoCareColors.errorBg
        : isDueSoon
            ? MotoCareColors.warningBg
            : MotoCareColors.successBg;
    final fg = isOverdue
        ? MotoCareColors.errorText
        : isDueSoon
            ? MotoCareColors.warningText
            : MotoCareColors.successText;
    final bar = isOverdue
        ? MotoCareColors.errorBar
        : isDueSoon
            ? MotoCareColors.warningBar
            : MotoCareColors.successBar;
    final badgeLabel =
        isOverdue ? 'Overdue' : isDueSoon ? 'Due soon' : 'On track';

    String subtitleText;
    if (isOverdue && rule.remainingKm != null && rule.remainingKm! <= 0) {
      subtitleText = 'Overdue by ${rule.remainingKm!.abs()} $unit';
    } else if (isOverdue) {
      subtitleText = 'Overdue by ${rule.remainingDays.abs()} days';
    } else if (rule.remainingKm != null) {
      subtitleText = '${rule.remainingKm} $unit left';
    } else {
      subtitleText = '${rule.remainingDays} days left';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MotoCareColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MotoCareColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: isOverdue ? 88 : 64,
            decoration: BoxDecoration(
              color: bar,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Text(
                        badgeLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: fg,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      subtitleText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: isOverdue ? fg : MotoCareColors.slate,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      rule.nameKm,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      rule.nameEn,
                      style: const TextStyle(
                          fontSize: 13, color: MotoCareColors.slate),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: rule.wearRatio.clamp(0.05, 1.0),
                    minHeight: 5,
                    backgroundColor: bg,
                    valueColor: AlwaysStoppedAnimation(bar),
                  ),
                ),
                if (isOverdue) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: onMarkDone,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: MotoCareColors.errorBg,
                      foregroundColor: MotoCareColors.errorText,
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('✓  ដូររួចរាល់ · Mark Done',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
