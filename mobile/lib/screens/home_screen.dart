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
            child: const Text('Cancel',
                style: TextStyle(color: MotoCareColors.slate)),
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
            style: ElevatedButton.styleFrom(
              backgroundColor: MotoCareColors.primary,
              foregroundColor: Colors.white,
            ),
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
                    style: ElevatedButton.styleFrom(
                      backgroundColor: MotoCareColors.primary,
                      foregroundColor: Colors.white,
                    ),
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
                          size: 56, color: MotoCareColors.primaryHighlight),
                      const SizedBox(height: 12),
                      const Text(
                        'No vehicles yet',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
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
                        style: ElevatedButton.styleFrom(
                          backgroundColor: MotoCareColors.primary,
                          foregroundColor: Colors.white,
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
            final healthPct = currentVehicle.overdueCount > 0 ? 67 : 96;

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
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: MotoCareColors.surface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: MotoCareColors.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                decoration: const BoxDecoration(
                                  color: MotoCareColors.primarySoft,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.two_wheeler_rounded,
                                  size: 16,
                                  color: MotoCareColors.primaryHighlight,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<int>(
                                    value: safeIdx,
                                    isExpanded: true,
                                    dropdownColor: MotoCareColors.surface,
                                    iconEnabledColor: MotoCareColors.slate,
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
                                              color: MotoCareColors.ink,
                                            ),
                                          ),
                                        ),
                                    ],
                                    onChanged: (idx) {
                                      if (idx != null) {
                                        ref
                                            .read(selectedVehicleIndexProvider
                                                .notifier)
                                            .state = idx;
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ],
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
                          backgroundColor: MotoCareColors.primarySoft,
                          foregroundColor: MotoCareColors.primaryHighlight,
                          side: const BorderSide(color: MotoCareColors.primary),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                        child: const Text(
                          '+ Add',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'សួស្តី, ${user?.fullName ?? 'Rider'}',
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: MotoCareColors.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              currentVehicle.overdueCount > 0
                                  ? '${currentVehicle.overdueCount} item(s) need your attention today'
                                  : 'All maintenance items are on track',
                              style: const TextStyle(
                                  fontSize: 13, color: MotoCareColors.slate),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Sign out',
                        onPressed: () =>
                            ref.read(authProvider.notifier).logout(),
                        style: IconButton.styleFrom(
                          backgroundColor: MotoCareColors.surface,
                          foregroundColor: MotoCareColors.slate,
                          side: const BorderSide(color: MotoCareColors.border),
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Carvora-inspired 3-column automotive telemetry hero card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: MotoCareColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: MotoCareColors.border),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _StatTile(
                                icon: Icons.speed_rounded,
                                iconColor: MotoCareColors.ink,
                                value: currentVehicle.currentOdometer != null
                                    ? '${currentVehicle.currentOdometer} ${currentVehicle.odometerUnit}'
                                    : 'Time-based',
                                label: 'Odometer',
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 62,
                              color: MotoCareColors.border,
                            ),
                            Expanded(
                              child: _StatTile(
                                icon: Icons.monitor_heart_outlined,
                                iconColor: MotoCareColors.successText,
                                value: '$healthPct%',
                                label: 'Health',
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 62,
                              color: MotoCareColors.border,
                            ),
                            Expanded(
                              child: _StatTile(
                                icon: Icons.warning_amber_rounded,
                                iconColor: currentVehicle.overdueCount > 0
                                    ? MotoCareColors.errorText
                                    : MotoCareColors.successText,
                                value: '${currentVehicle.overdueCount} due',
                                label: 'Overdue',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: healthPct / 100.0,
                                  minHeight: 7,
                                  backgroundColor: MotoCareColors.inputBg,
                                  valueColor: const AlwaysStoppedAnimation(
                                      MotoCareColors.primary),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            ElevatedButton(
                              onPressed: () => _showUpdateOdometerDialog(
                                  context, ref, currentVehicle),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: MotoCareColors.primary,
                                foregroundColor: Colors.white,
                                shape: const StadiumBorder(),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                minimumSize: const Size(0, 34),
                              ),
                              child: Text(
                                'Update ${currentVehicle.odometerUnit}',
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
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
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: MotoCareColors.ink),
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
            shape: const StadiumBorder(),
            icon: const Icon(Icons.add),
            label: const Text(
              'Log Service',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          );
        },
        orElse: () => null,
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: MotoCareColors.inputBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: MotoCareColors.border),
          ),
          child: Icon(icon, size: 18, color: iconColor),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: MotoCareColors.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: MotoCareColors.slate,
          ),
        ),
      ],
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
    final statusIcon = isOverdue
        ? Icons.warning_amber_rounded
        : isDueSoon
            ? Icons.schedule_rounded
            : Icons.check_rounded;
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MotoCareColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: isOverdue ? 96 : 70,
            decoration: BoxDecoration(
              color: bar,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(statusIcon, size: 18, color: fg),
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
                    Expanded(
                      child: Text(
                        subtitleText,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: isOverdue ? fg : MotoCareColors.slate,
                        ),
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
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: MotoCareColors.ink,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        rule.nameEn,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: MotoCareColors.slate,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: rule.wearRatio.clamp(0.05, 1.0),
                    minHeight: 5,
                    backgroundColor: MotoCareColors.inputBg,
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
                      side: const BorderSide(color: MotoCareColors.errorBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text(
                      '✓  ដូររួចរាល់ · Mark Done',
                      style:
                          TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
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
