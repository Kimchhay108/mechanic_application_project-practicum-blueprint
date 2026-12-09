import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../providers/app_providers.dart';

class AddVehicleScreen extends ConsumerStatefulWidget {
  const AddVehicleScreen({super.key});

  @override
  ConsumerState<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends ConsumerState<AddVehicleScreen> {
  String _selectedType = 'scooter';
  String? _selectedModelId;
  String _unit = 'km';
  bool _unknownOdometer = false;
  bool _saving = false;
  String? _error;
  final _odoCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();

  @override
  void dispose() {
    _odoCtrl.dispose();
    _plateCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    int? odo;
    if (!_unknownOdometer && _odoCtrl.text.trim().isNotEmpty) {
      odo = int.tryParse(_odoCtrl.text.trim());
      if (odo == null || odo < 0) {
        setState(() => _error = 'Please enter a valid positive odometer reading');
        return;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(motoCareServiceProvider).createVehicle(
            vehicleType: _selectedType,
            vehicleModelId: _selectedModelId,
            licensePlate: _plateCtrl.text.trim().isEmpty ? null : _plateCtrl.text.trim(),
            currentOdometer: odo,
            odometerUnit: _unit,
          );
      ref.invalidate(vehiclesProvider);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final modelsAsync = ref.watch(vehicleModelsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add a vehicle', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            Text('Just the basics — you can edit this later.',
                style: TextStyle(fontSize: 12, color: MotoCareColors.slate)),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _StepHeader(step: '1', title: 'Vehicle type'),
            const SizedBox(height: 12),
            Row(
              children: [
                _TypeCard(
                  label: 'Scooter',
                  icon: Icons.electric_moped_rounded,
                  selected: _selectedType == 'scooter',
                  onTap: () => setState(() {
                    _selectedType = 'scooter';
                    _selectedModelId = null;
                  }),
                ),
                const SizedBox(width: 10),
                _TypeCard(
                  label: 'Motorcycle',
                  icon: Icons.two_wheeler_rounded,
                  selected: _selectedType == 'motorcycle',
                  onTap: () => setState(() {
                    _selectedType = 'motorcycle';
                    _selectedModelId = null;
                  }),
                ),
                const SizedBox(width: 10),
                _TypeCard(
                  label: 'Car',
                  icon: Icons.directions_car_rounded,
                  selected: _selectedType == 'car',
                  onTap: () => setState(() {
                    _selectedType = 'car';
                    _selectedModelId = null;
                  }),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const _StepHeader(step: '2', title: 'Make & model', optional: true),
            const SizedBox(height: 10),
            modelsAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Using default rules for selected vehicle type'),
              data: (models) {
                final filtered = models
                    .where((m) => m.vehicleType == _selectedType && m.make != 'Generic')
                    .toList();
                return DropdownButtonFormField<String?>(
                  value: _selectedModelId,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: MotoCareColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: MotoCareColors.border),
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text("I don't know my model (use vehicle type)"),
                    ),
                    ...filtered.map(
                      (VehicleModelOption m) => DropdownMenuItem<String?>(
                        value: m.id,
                        child: Text(m.displayName),
                      ),
                    ),
                  ],
                  onChanged: (val) => setState(() => _selectedModelId = val),
                );
              },
            ),
            const SizedBox(height: 24),
            const _StepHeader(step: '3', title: 'Current odometer', optional: true),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _odoCtrl,
                    enabled: !_unknownOdometer,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'e.g. 12450',
                      filled: true,
                      fillColor: MotoCareColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'km', label: Text('km')),
                    ButtonSegment(value: 'mi', label: Text('mi')),
                  ],
                  selected: {_unit},
                  onSelectionChanged: (s) => setState(() => _unit = s.first),
                ),
              ],
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _unknownOdometer,
              onChanged: (v) => setState(() => _unknownOdometer = v ?? false),
              title: const Text(
                "My odometer is broken / I don't know my km",
                style: TextStyle(fontSize: 13, color: MotoCareColors.slate),
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _plateCtrl,
              decoration: InputDecoration(
                labelText: 'License plate (Optional)',
                hintText: 'e.g. 1JJ-8888',
                filled: true,
                fillColor: MotoCareColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: MotoCareColors.errorText)),
            ],
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: MotoCareColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _saving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Save Vehicle  →',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  final String step;
  final String title;
  final bool optional;

  const _StepHeader({required this.step, required this.title, this.optional = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: MotoCareColors.primary,
          child: Text(step,
              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        const Spacer(),
        if (optional)
          const Text('Optional', style: TextStyle(fontSize: 12, color: MotoCareColors.slate)),
      ],
    );
  }
}

class _TypeCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TypeCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: selected ? MotoCareColors.navySoft : MotoCareColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? MotoCareColors.primary : MotoCareColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon,
                  size: 28,
                  color: selected ? MotoCareColors.primary : MotoCareColors.secondary),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? MotoCareColors.primary : MotoCareColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
