// openstreetmap.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_location_marker/flutter_map_location_marker.dart';
import 'package:latlong2/latlong.dart';
import 'package:location/location.dart';
import 'package:http/http.dart' as http;
import 'featurecollection.dart';
import 'earthquake_list_page.dart';

class OpenstreetmapScreen extends StatefulWidget {
  const OpenstreetmapScreen({super.key});

  @override
  State<OpenstreetmapScreen> createState() => _OpenstreetmapScreenState();
}

class _OpenstreetmapScreenState extends State<OpenstreetmapScreen> {
  final MapController _mapController = MapController();
  final Location _location = Location();

  LatLng? _currentLocation;
  FeatureCollection? _featureCollection;
  List<Marker> _earthquakeMarkers = [];
  bool _isLoading = true;

  // Center of Malaysia and search radius (approx. 1500 km)
  final LatLng malaysiaCenter = const LatLng(4.2105, 101.9758);
  final double searchRadiusKm = 1500;

  @override
  void initState() {
    super.initState();
    _initializeLocation();
    _fetchEarthquakes();
  }

  Future<void> _initializeLocation() async {
    if (!await _checkPermissions()) {
      setState(() => _isLoading = false);
      return;
    }

    _location.onLocationChanged.listen((loc) {
      if (loc.latitude != null && loc.longitude != null) {
        setState(() {
          _currentLocation = LatLng(loc.latitude!, loc.longitude!);
          _isLoading = false;
        });
      }
    }, onError: (e) {
      setState(() => _isLoading = false);
      _showMessage("Location error: $e");
    });
  }

  Future<bool> _checkPermissions() async {
    if (!await _location.serviceEnabled()) {
      if (!await _location.requestService()) return false;
    }

    var permission = await _location.hasPermission();
    if (permission == PermissionStatus.denied) {
      permission = await _location.requestPermission();
    }

    return permission == PermissionStatus.granted;
  }
  Future<void> _fetchEarthquakes() async {
    try {
      final url = Uri.parse('https://api.data.gov.my/weather/warning/earthquake');
      final response = await http.get(url);

      if (response.statusCode != 200) {
        throw Exception("Failed to fetch Malaysia earthquake data");
      }

      final List<dynamic> jsonData = json.decode(response.body);

      // Convert API JSON into Feature objects
      final features = jsonData.map<Feature>((e) {
        final lat = (e['lat'] as num).toDouble();
        final lon = (e['lon'] as num).toDouble();
        final mag = (e['magdefault'] as num?)?.toDouble() ?? 0.0;
        final place = e['location'] ?? 'Unknown location';
        final time = DateTime.parse(e['utcdatetime']).millisecondsSinceEpoch;

        return Feature(
          type: 'Feature',
          id: '${lat}_${lon}_$time',
          properties: FeatureProperties(
            place: place,
            mag: mag,
            time: time,
            updated: time,
            tz: null,
            url: '',
            felt: null,
            cdi: null,
            mmi: null,
            alert: null,
            status: 'automatic',
            tsunami: null,
            sig: 0,
            code: '',
            sources: '',
            types: '',
            nst: null,
            dmin: null,
            rms: null,
            gap: null,
            magtype: null,
          ),
          geometry: FeatureGeometry(
            type: 'Point',
            coordinates: [lon, lat],
          ),
        );
      }).toList();

      // STRICT Malaysia bounding box filter
      final malaysiaFeatures = features.where((f) {
        final lat = f.latitude;
        final lon = f.longitude;
        return lat >= 0.85 && lat <= 7.5 && lon >= 99.5 && lon <= 119.3;
      }).toList();

      // Build markers
      final markers = malaysiaFeatures.map((f) {
        final mag = f.properties.mag ?? 0.0;
        Color color;
        if (mag >= 5.0) {
          color = Colors.red;
        } else if (mag >= 3.0) {
          color = Colors.orange;
        } else {
          color = Colors.yellow;
        }

        return Marker(
          point: LatLng(f.latitude, f.longitude),
          width: 40,
          height: 40,
          child: GestureDetector(
            onTap: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text("Earthquake Info"),
                  content: Text(
                    "Place: ${f.properties.place}\n"
                        "Magnitude: $mag\n"
                        "Time: ${DateTime.fromMillisecondsSinceEpoch(f.properties.time).toLocal()}",
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text("Close"),
                    )
                  ],
                ),
              );
            },
            child: Icon(Icons.warning, color: color, size: 40),
          ),
        );
      }).toList();

      setState(() {
        _featureCollection = FeatureCollection(
          type: 'FeatureCollection',
          metadata: FeatureMetaData(
            generated: DateTime.now().millisecondsSinceEpoch,
            url: url.toString(),
            title: "Malaysia Earthquakes",
            status: 200,
            api: "metmalaysia",
            count: malaysiaFeatures.length,
          ),
          features: malaysiaFeatures,
        );

        _earthquakeMarkers = markers;
      });

    } catch (e) {
      _showMessage("Failed to load earthquakes: $e");
    }
  }





  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _goToCurrentLocation() async {
    try {
      final loc = await _location.getLocation();
      if (loc.latitude != null && loc.longitude != null) {
        final latlng = LatLng(loc.latitude!, loc.longitude!);
        setState(() => _currentLocation = latlng);
        _mapController.move(latlng, 15);
      }
    } catch (e) {
      _showMessage("Failed to get location: $e");
    }
  }

  void _openEarthquakeList() {
    if (_featureCollection == null || _featureCollection!.features.isEmpty) {
      _showMessage("No earthquake data available.");
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EarthquakeListPage(
          features: _featureCollection!.features,
          onSelect: (LatLng loc) {
            _mapController.move(loc, 10);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Malaysia Condition"),
        backgroundColor: Colors.green,
      ),
      body: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: _currentLocation ?? malaysiaCenter,
          initialZoom: 6.5,
          minZoom: 6.5,
          maxZoom: 18,
        ),
        children: [
          TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'),
          MarkerLayer(markers: _earthquakeMarkers),
          CurrentLocationLayer(
            style: LocationMarkerStyle(
              marker: DefaultLocationMarker(
                color: Colors.blue,
                child: const Icon(Icons.location_pin, color: Colors.white),
              ),
              markerSize: const Size(35, 35),
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            backgroundColor: Colors.red,
            onPressed: _goToCurrentLocation,
            child: const Icon(Icons.my_location),
          ),
          const SizedBox(height: 20),
          FloatingActionButton(
            backgroundColor: Colors.orange,
            onPressed: _openEarthquakeList,
            child: const Icon(Icons.warning),
          ),
        ],
      ),
    );
  }
}
