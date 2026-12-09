import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmaps;
import 'package:latlong2/latlong.dart' as ll;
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

class MotoCareMapView extends StatefulWidget {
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
    this.height = 240,
    this.garages = const [],
    this.showGeofence = true,
    this.onTapLocation,
  });

  @override
  State<MotoCareMapView> createState() => _MotoCareMapViewState();
}

class _MotoCareMapViewState extends State<MotoCareMapView> {
  final MapController _mapController = MapController();
  String? _selectedGarageName;

  bool get _supportsGoogleMap =>
      AppConfig.hasGoogleMapsKey &&
      (kIsWeb ||
          defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void didUpdateWidget(covariant MotoCareMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_supportsGoogleMap &&
        (oldWidget.latitude != widget.latitude ||
            oldWidget.longitude != widget.longitude)) {
      _mapController.move(
        ll.LatLng(widget.latitude, widget.longitude),
        widget.garages.isEmpty ? 16.0 : 14.0,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_supportsGoogleMap) {
      final markers = <gmaps.Marker>{
        if (widget.garages.isEmpty)
          gmaps.Marker(
            markerId: const gmaps.MarkerId('selected_pin'),
            position: gmaps.LatLng(widget.latitude, widget.longitude),
            infoWindow: const gmaps.InfoWindow(title: 'Pinned Mechanic (50m)'),
          ),
        ...widget.garages.map(
          (g) => gmaps.Marker(
            markerId: gmaps.MarkerId(g.id),
            position: gmaps.LatLng(g.latitude, g.longitude),
            infoWindow: gmaps.InfoWindow(
              title: g.name,
              snippet: g.address ?? '${g.radiusMeters}m geofence',
            ),
          ),
        ),
      };

      final circles = <gmaps.Circle>{
        if (widget.showGeofence)
          gmaps.Circle(
            circleId: const gmaps.CircleId('geofence_50m'),
            center: gmaps.LatLng(widget.latitude, widget.longitude),
            radius: 50,
            fillColor: MotoCareColors.primary.withValues(alpha: 0.18),
            strokeColor: MotoCareColors.primaryHighlight,
            strokeWidth: 2,
          ),
      };

      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: gmaps.GoogleMap(
            initialCameraPosition: gmaps.CameraPosition(
              target: gmaps.LatLng(widget.latitude, widget.longitude),
              zoom: widget.garages.isEmpty ? 16 : 13.5,
            ),
            style: _carvoraDarkMapStyle,
            markers: markers,
            circles: circles,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            onTap: widget.onTapLocation == null
                ? null
                : (pos) => widget.onTapLocation!(pos.latitude, pos.longitude),
          ),
        ),
      );
    }

    final center = ll.LatLng(widget.latitude, widget.longitude);
    final markers = <Marker>[
      if (widget.garages.isEmpty)
        Marker(
          point: center,
          width: 40,
          height: 40,
          child: Container(
            decoration: BoxDecoration(
              color: MotoCareColors.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: MotoCareColors.primary.withValues(alpha: 0.65),
                  blurRadius: 14,
                ),
              ],
            ),
            child: const Icon(Icons.location_on, color: Colors.white, size: 20),
          ),
        ),
      ...widget.garages.map(
        (g) => Marker(
          point: ll.LatLng(g.latitude, g.longitude),
          width: 38,
          height: 38,
          child: GestureDetector(
            onTap: () => setState(() => _selectedGarageName = g.name),
            child: Container(
              decoration: BoxDecoration(
                color: g.isUserPin
                    ? MotoCareColors.primary
                    : MotoCareColors.successBar,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: (g.isUserPin
                            ? MotoCareColors.primary
                            : MotoCareColors.successBar)
                        .withValues(alpha: 0.55),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Icon(
                g.isUserPin ? Icons.push_pin_rounded : Icons.build_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ),
      ),
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: widget.height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: MotoCareColors.inputBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: MotoCareColors.border),
        ),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: center,
                initialZoom: widget.garages.isEmpty ? 16.0 : 13.5,
                onTap: widget.onTapLocation == null
                    ? null
                    : (_, point) => widget.onTapLocation!(
                          double.parse(point.latitude.toStringAsFixed(6)),
                          double.parse(point.longitude.toStringAsFixed(6)),
                        ),
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.motocare.cambodia',
                ),
                if (widget.showGeofence)
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: center,
                        radius: 50,
                        useRadiusInMeter: true,
                        color: MotoCareColors.primary.withValues(alpha: 0.18),
                        borderColor: MotoCareColors.primaryHighlight,
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                MarkerLayer(markers: markers),
              ],
            ),
            if (_selectedGarageName != null)
              Positioned(
                left: 12,
                top: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: MotoCareColors.surface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: MotoCareColors.border),
                  ),
                  child: Text(
                    _selectedGarageName!,
                    style: const TextStyle(
                      fontSize: 12,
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
                  color: MotoCareColors.surface.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: MotoCareColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.showGeofence
                          ? '50m alert area · Tap map to move'
                          : '${widget.garages.length} garage pin(s)',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        color: MotoCareColors.ink,
                      ),
                    ),
                    Text(
                      '${widget.latitude.toStringAsFixed(4)}, ${widget.longitude.toStringAsFixed(4)}',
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
    );
  }
}
