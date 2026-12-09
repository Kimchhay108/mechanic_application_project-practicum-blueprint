import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';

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
            phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
            address: _addrCtrl.text.trim().isEmpty ? null : _addrCtrl.text.trim(),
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
                color: MotoCareColors.navySoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFC7D2FE)),
              ),
              child: const Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(Icons.location_on_outlined,
                        color: MotoCareColors.primary),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Save a trusted roadside mechanic',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 13)),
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
              decoration: InputDecoration(
                labelText: 'Shop name',
                filled: true,
                fillColor: MotoCareColors.surface,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Phone number',
                filled: true,
                fillColor: MotoCareColors.surface,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _addrCtrl,
              decoration: InputDecoration(
                labelText: 'Address or landmark',
                prefixIcon: const Icon(Icons.location_on_outlined),
                filled: true,
                fillColor: MotoCareColors.surface,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              height: 160,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFEBF0EC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: MotoCareColors.border),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: MotoCareColors.primary.withValues(alpha: 0.12),
                      border: Border.all(color: MotoCareColors.primary),
                    ),
                  ),
                  const CircleAvatar(
                    radius: 16,
                    backgroundColor: MotoCareColors.primary,
                    child: Icon(Icons.location_on, color: Colors.white, size: 18),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: MotoCareColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: MotoCareColors.border),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('50m alert area',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 11)),
                          Text('Notify after 15 min',
                              style: TextStyle(
                                  fontSize: 10, color: MotoCareColors.slate)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: MotoCareColors.errorText)),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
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
