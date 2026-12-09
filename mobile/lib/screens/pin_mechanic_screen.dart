import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../widgets/motocare_map_view.dart';

class PinMechanicScreen extends ConsumerStatefulWidget {
  const PinMechanicScreen({super.key});

  @override
  ConsumerState<PinMechanicScreen> createState() => _PinMechanicScreenState();
}

class _PinMechanicScreenState extends ConsumerState<PinMechanicScreen> {
  final _nameCtrl = TextEditingController(text: 'ជាង រិទ្ធ ជួសជុលម៉ូតូ');
  final _phoneCtrl = TextEditingController(text: '+85512888999');
  final _addrCtrl =
      TextEditingController(text: 'Near RUPP, Russian Federation Blvd');
  double _latitude = 11.5682710;
  double _longitude = 104.8907320;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addrCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Shop name is required');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(motoCareServiceProvider).pinGarage(
            name: _nameCtrl.text.trim(),
            phone:
                _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
            address:
                _addrCtrl.text.trim().isEmpty ? null : _addrCtrl.text.trim(),
            latitude: _latitude,
            longitude: _longitude,
          );
      ref.invalidate(garagesProvider);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pin your mechanic',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            Text('Get a reminder when you visit this shop.',
                style: TextStyle(fontSize: 12, color: MotoCareColors.slate)),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: MotoCareColors.primarySoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MotoCareColors.primary),
              ),
              child: const Row(
                children: [
                  CircleAvatar(
                    backgroundColor: MotoCareColors.inputBg,
                    child: Icon(Icons.location_on_outlined,
                        color: MotoCareColors.primaryHighlight),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Save a trusted roadside mechanic',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: MotoCareColors.ink)),
                        Text("We'll only use this location for arrival alerts.",
                            style: TextStyle(
                                fontSize: 11, color: MotoCareColors.slate)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Shop name'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone number'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _addrCtrl,
              decoration: const InputDecoration(
                labelText: 'Address or landmark',
                prefixIcon: Icon(
                  Icons.location_on_outlined,
                  color: MotoCareColors.primaryHighlight,
                ),
              ),
            ),
            const SizedBox(height: 18),
            MotoCareMapView(
              latitude: _latitude,
              longitude: _longitude,
              height: 180,
              showGeofence: true,
              onTapLocation: (lat, lng) => setState(() {
                _latitude = lat;
                _longitude = lng;
              }),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!,
                  style: const TextStyle(color: MotoCareColors.errorText)),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: MotoCareColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: _saving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Save Mechanic  →',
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
