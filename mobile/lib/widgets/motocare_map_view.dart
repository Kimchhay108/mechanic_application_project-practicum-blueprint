import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmaps;
import 'package:latlong2/latlong.dart' as ll;
import '../core/config.dart';
import '../core/theme.dart';
import '../models/models.dart';

class MotoCareMapView extends StatefulWidget {
  final double latitude;
  final double longitude;
  final double height;
  final List<GarageItem> garages;
  final bool showGeofence;
  final bool allowFullScreen;
  final void Function(double lat, double lng)? onTapLocation;

  const MotoCareMapView({
    super.key,
    required this.latitude,
    required this.longitude,
    this.height = 240,
    this.garages = const [],
    this.showGeofence = true,
    this.allowFullScreen = true,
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

  Future<void> _openFullScreen() async {
    final result = await Navigator.push<({double lat, double lng})>(
      context,
      MaterialPageRoute(
        builder: (_) => FullScreenMapPage(
          latitude: widget.latitude,
          longitude: widget.longitude,
          garages: widget.garages,
          showGeofence: widget.showGeofence,
          canPickLocation: widget.onTapLocation != null,
        ),
      ),
    );
    if (result != null && widget.onTapLocation != null) {
      widget.onTapLocation!(result.lat, result.lng);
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
            strokeColor: MotoCareColors.primary,
            strokeWidth: 2,
          ),
      };

      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: Stack(
            children: [
              gmaps.GoogleMap(
                initialCameraPosition: gmaps.CameraPosition(
                  target: gmaps.LatLng(widget.latitude, widget.longitude),
                  zoom: widget.garages.isEmpty ? 16 : 13.5,
                ),
                markers: markers,
                circles: circles,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: true,
                onTap: widget.onTapLocation == null
                    ? (_) {
                        if (widget.allowFullScreen) _openFullScreen();
                      }
                    : (pos) =>
                        widget.onTapLocation!(pos.latitude, pos.longitude),
              ),
              if (widget.allowFullScreen)
                Positioned(
                  right: 12,
                  top: 12,
                  child: _FullScreenButton(onTap: _openFullScreen),
                ),
            ],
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
          child: const Icon(
            Icons.location_on,
            color: Color(0xFFEA4335),
            size: 38,
          ),
        ),
      ...widget.garages.map(
        (g) => Marker(
          point: ll.LatLng(g.latitude, g.longitude),
          width: 38,
          height: 38,
          child: GestureDetector(
            onTap: () => setState(() => _selectedGarageName = g.name),
            child: Icon(
              Icons.location_on,
              color: g.isUserPin
                  ? const Color(0xFFEA4335)
                  : const Color(0xFF1A73E8),
              size: 36,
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
          color: const Color(0xFFE5E7EB),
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
                    ? (_, __) {
                        if (widget.allowFullScreen) _openFullScreen();
                      }
                    : (_, point) => widget.onTapLocation!(
                          double.parse(point.latitude.toStringAsFixed(6)),
                          double.parse(point.longitude.toStringAsFixed(6)),
                        ),
              ),
              children: [
                TileLayer(
                  urlTemplate: AppConfig.hasMapTilerKey
                      ? 'https://api.maptiler.com/maps/outdoor-v4/256/{z}/{x}/{y}.png?key=${AppConfig.mapTilerApiKey}'
                      : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.motocare.cambodia',
                ),
                if (widget.showGeofence)
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: center,
                        radius: 50,
                        useRadiusInMeter: true,
                        color: const Color(0xFF1A73E8).withValues(alpha: 0.16),
                        borderColor: const Color(0xFF1A73E8),
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                MarkerLayer(markers: markers),
              ],
            ),
            if (widget.allowFullScreen)
              Positioned(
                right: 12,
                top: 12,
                child: _FullScreenButton(onTap: _openFullScreen),
              ),
            if (_selectedGarageName != null)
              Positioned(
                left: 12,
                top: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: MotoCareColors.surface.withValues(alpha: 0.94),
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
              child: GestureDetector(
                onTap: widget.allowFullScreen ? _openFullScreen : null,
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
                            : '${widget.garages.length} garage pin(s) · Tap to expand',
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
            ),
          ],
        ),
      ),
    );
  }
}

class _FullScreenButton extends StatelessWidget {
  final VoidCallback onTap;
  const _FullScreenButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MotoCareColors.surface.withValues(alpha: 0.92),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: MotoCareColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: const Padding(
          padding: EdgeInsets.all(8),
          child: Icon(
            Icons.fullscreen_rounded,
            size: 20,
            color: MotoCareColors.ink,
          ),
        ),
      ),
    );
  }
}

class FullScreenMapPage extends StatefulWidget {
  final double latitude;
  final double longitude;
  final List<GarageItem> garages;
  final bool showGeofence;
  final bool canPickLocation;

  const FullScreenMapPage({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.garages,
    required this.showGeofence,
    required this.canPickLocation,
  });

  @override
  State<FullScreenMapPage> createState() => _FullScreenMapPageState();
}

class _FullScreenMapPageState extends State<FullScreenMapPage> {
  late double _lat = widget.latitude;
  late double _lng = widget.longitude;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.canPickLocation ? 'Pick Mechanic Location' : 'Garages Map',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          if (widget.canPickLocation)
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, (lat: _lat, lng: _lng)),
              child: const Text(
                'Confirm',
                style: TextStyle(
                  color: MotoCareColors.primaryHighlight,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => MotoCareMapView(
          latitude: _lat,
          longitude: _lng,
          height: constraints.maxHeight,
          garages: widget.garages,
          showGeofence: widget.showGeofence,
          allowFullScreen: false,
          onTapLocation: widget.canPickLocation
              ? (lat, lng) => setState(() {
                    _lat = lat;
                    _lng = lng;
                  })
              : null,
        ),
      ),
    );
  }
}
