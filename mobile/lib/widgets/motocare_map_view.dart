import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../models/models.dart';

const String _carvoraDarkMapStyle = '''
[
  {"elementType":"geometry","stylers":[{"color":"#14151c"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#8e92a4"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#0a0b0f"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#1c1e28"}]},
  {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#2a2d3a"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#262a3a"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#0a0b0f"}]},
  {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#102820"}]}
]
''';

class MotoCareMapView extends StatelessWidget {
  final double latitude;
  final double longitude;
  final double height;
  final List<GarageItem> garages;
  final bool showGeofence;
  final void Function(double lat, double lng)? onTapLocation;

  const MotoCareMapView({
    super.key,
    required this.latitude,
    required this.longitude,
    this.height = 190,
    this.garages = const [],
    this.showGeofence = true,
    this.onTapLocation,
  });

  bool get _supportsGoogleMap =>
      AppConfig.hasGoogleMapsKey &&
      (kIsWeb ||
          defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Widget build(BuildContext context) {
    if (_supportsGoogleMap) {
      final markers = <Marker>{
        if (garages.isEmpty)
          Marker(
            markerId: const MarkerId('selected_pin'),
            position: LatLng(latitude, longitude),
            infoWindow: const InfoWindow(title: 'Pinned Mechanic (50m)'),
          ),
        ...garages.map(
          (g) => Marker(
            markerId: MarkerId(g.id),
            position: LatLng(g.latitude, g.longitude),
            infoWindow: InfoWindow(
              title: g.name,
              snippet: g.address ?? '${g.radiusMeters}m geofence',
            ),
          ),
        ),
      };

      final circles = <Circle>{
        if (showGeofence)
          Circle(
            circleId: const CircleId('geofence_50m'),
            center: LatLng(latitude, longitude),
            radius: 50,
            fillColor: MotoCareColors.primary.withValues(alpha: 0.18),
            strokeColor: MotoCareColors.primaryHighlight,
            strokeWidth: 2,
          ),
      };

      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: GoogleMap(
            initialCameraPosition: CameraPosition(
              target: LatLng(latitude, longitude),
              zoom: garages.isEmpty ? 16 : 13.5,
            ),
            style: _carvoraDarkMapStyle,
            markers: markers,
            circles: circles,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            onTap: onTapLocation == null
                ? null
                : (pos) => onTapLocation!(pos.latitude, pos.longitude),
          ),
        ),
      );
    }

    // Dark-mode interactive preview when Google Maps API key is not yet set or on desktop
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: GestureDetector(
        onTapDown: onTapLocation == null
            ? null
            : (details) {
                final dx = (details.localPosition.dx - 160) / 10000;
                final dy = (85 - details.localPosition.dy) / 10000;
                onTapLocation!(
                  double.parse((latitude + dy).toStringAsFixed(6)),
                  double.parse((longitude + dx).toStringAsFixed(6)),
                );
              },
        child: Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: MotoCareColors.inputBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MotoCareColors.border),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: height * 0.40,
                child: Container(height: 12, color: MotoCareColors.surface),
              ),
              Positioned(
                top: 0,
                bottom: 0,
                left: 145,
                child: Container(width: 12, color: MotoCareColors.surface),
              ),
              const Positioned(
                left: 16,
                top: 14,
                child: Text(
                  'Phnom Penh · Russian Blvd',
                  style: TextStyle(fontSize: 10, color: MotoCareColors.muted),
                ),
              ),
              if (showGeofence)
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: MotoCareColors.primary.withValues(alpha: 0.16),
                    border: Border.all(
                      color: MotoCareColors.primaryHighlight,
                      width: 1.5,
                    ),
                  ),
                ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: MotoCareColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: MotoCareColors.primary.withValues(alpha: 0.6),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child:
                    const Icon(Icons.location_on, color: Colors.white, size: 18),
              ),
              if (garages.isNotEmpty)
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: MotoCareColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: MotoCareColors.border),
                    ),
                    child: Text(
                      '${garages.length} garage pin(s)',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: MotoCareColors.ink,
                      ),
                    ),
                  ),
                ),
              Positioned(
                right: 12,
                bottom: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: MotoCareColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: MotoCareColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        showGeofence ? '50m alert area' : 'Google Maps Ready',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                          color: MotoCareColors.ink,
                        ),
                      ),
                      Text(
                        '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: MotoCareColors.slate,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
