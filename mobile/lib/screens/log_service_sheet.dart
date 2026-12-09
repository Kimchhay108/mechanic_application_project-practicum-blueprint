import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';

class LogServiceSheet extends ConsumerStatefulWidget {
  final String vehicleId;
  final String? initialComponentCode;
  final int? initialOdometer;
  final String? initialGarageId;

  const LogServiceSheet({
    super.key,
    required this.vehicleId,
    this.initialComponentCode,
    this.initialOdometer,
    this.initialGarageId,
  });

  @override
  ConsumerState<LogServiceSheet> createState() => _LogServiceSheetState();
}

class _LogServiceSheetState extends ConsumerState<LogServiceSheet> {
  final _costCtrl = TextEditingController(text: '5.00');
  late final TextEditingController _odoCtrl;
  final Set<String> _selectedCodes = {};
  String _currency = 'USD';
  String? _garageId;
  bool _saving = false;
  String? _error;

  static const _presets = [
    ('ENGINE_OIL', 'ប្រេងម៉ាស៊ីន (Oil)'),
    ('DRIVE_BELT', 'ខ្សែពាន (Belt)'),
    ('SPARK_PLUG', 'ប៊ូស៊ី (Spark Plug)'),
    ('BRAKE_PADS', 'ស្បែកហ្វ្រាំង (Brake Pads)'),
    ('DRIVE_CHAIN', 'ច្រវាក់ (Chain)'),
  ];

  @override
  void initState() {
    super.initState();
    _selectedCodes.add(widget.initialComponentCode ?? 'ENGINE_OIL');
    _odoCtrl = TextEditingController(
      text: widget.initialOdometer != null ? '${widget.initialOdometer}' : '',
    );
    _garageId = widget.initialGarageId;
  }

  @override
  void dispose() {
    _costCtrl.dispose();
    _odoCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_selectedCodes.isEmpty) {
      setState(() => _error = 'Select at least one maintenance item');
      return;
    }

    final rawCost = double.tryParse(_costCtrl.text.trim()) ?? 0;
    final costCents =
        _currency == 'USD' ? (rawCost * 100).round() : rawCost.round();
    final odo = _odoCtrl.text.trim().isEmpty
        ? null
        : int.tryParse(_odoCtrl.text.trim());

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(motoCareServiceProvider).logService(
            vehicleId: widget.vehicleId,
            garageId: _garageId,
            odometerKm: odo,
            totalCostCents: costCents < 0 ? 0 : costCents,
            currency: _currency,
            componentCodes: _selectedCodes.toList(),
          );
      ref.invalidate(vehiclesProvider);
      ref.invalidate(remindersProvider(widget.vehicleId));
      ref.invalidate(serviceLogsProvider(widget.vehicleId));
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('បានរក្សាទុកការជួសជុលដោយជោគជ័យ (Service saved)'),
          ),
        );
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final garagesAsync = ref.watch(garagesProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: MotoCareColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Log Service',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: MotoCareColors.ink,
                      ),
                    ),
                    Text(
                      'កត់ត្រាការជួសជុល',
                      style:
                          TextStyle(fontSize: 13, color: MotoCareColors.slate),
                    ),
                  ],
                ),
                InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: MotoCareColors.inputBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: MotoCareColors.border),
                    ),
                    child: const Icon(Icons.close,
                        size: 18, color: MotoCareColors.slate),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'What was serviced?',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: MotoCareColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presets.map((p) {
                final selected = _selectedCodes.contains(p.$1);
                return FilterChip(
                  label: Text(
                    p.$2,
                    style: TextStyle(
                      color: selected
                          ? MotoCareColors.ink
                          : MotoCareColors.slate,
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                  selected: selected,
                  backgroundColor: MotoCareColors.inputBg,
                  selectedColor: MotoCareColors.primarySoft,
                  checkmarkColor: MotoCareColors.primaryHighlight,
                  side: BorderSide(
                    color: selected
                        ? MotoCareColors.primary
                        : MotoCareColors.border,
                  ),
                  shape: const StadiumBorder(),
                  onSelected: (val) => setState(() {
                    if (val) {
                      _selectedCodes.add(p.$1);
                    } else {
                      _selectedCodes.remove(p.$1);
                    }
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _costCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Cost',
                      prefixText: _currency == 'USD' ? '\$ ' : '៛ ',
                      prefixStyle: const TextStyle(
                        color: MotoCareColors.primaryHighlight,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _odoCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Odometer · Optional',
                      suffixText: 'km',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'USD', label: Text('\$ USD')),
                ButtonSegment(value: 'KHR', label: Text('៛ KHR')),
              ],
              selected: {_currency},
              onSelectionChanged: (s) => setState(() => _currency = s.first),
            ),
            const SizedBox(height: 14),
            garagesAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (garages) => DropdownButtonFormField<String?>(
                value: _garageId,
                dropdownColor: MotoCareColors.surface,
                decoration: const InputDecoration(
                  labelText: 'Garage · Optional',
                  prefixIcon: Icon(
                    Icons.location_on_outlined,
                    color: MotoCareColors.primaryHighlight,
                  ),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Roadside mechanic (not specified)'),
                  ),
                  ...garages.map(
                    (g) => DropdownMenuItem<String?>(
                      value: g.id,
                      child: Text(g.name, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _garageId = v),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!,
                  style: const TextStyle(color: MotoCareColors.errorText)),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 54,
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
                    : const Text('Save Record  →',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
