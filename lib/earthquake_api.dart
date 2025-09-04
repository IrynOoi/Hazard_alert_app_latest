// earthquake_api.dart
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class Earthquake {
  final String place;
  final double magnitude;
  final LatLng location;
  final DateTime time;

  Earthquake({
    required this.place,
    required this.magnitude,
    required this.location,
    required this.time,
  });
}

// Fetch earthquake data from USGS
Future<List<Earthquake>> fetchEarthquakes() async {
  final url = Uri.parse(
      'https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/all_day.geojson');
  final response = await http.get(url);

  if (response.statusCode != 200) {
    throw Exception('Failed to load earthquake data');
  }

  final data = json.decode(response.body);
  final List<Earthquake> earthquakes = [];

  for (var feature in data['features']) {
    final props = feature['properties'];
    final coords = feature['geometry']['coordinates']; // [lon, lat, depth]

    final earthquake = Earthquake(
      place: props['place'] ?? 'Unknown',
      magnitude: props['mag']?.toDouble() ?? 0.0,
      location: LatLng(coords[1], coords[0]),
      time: DateTime.fromMillisecondsSinceEpoch(props['time']),
    );

    earthquakes.add(earthquake);
  }

  return earthquakes;
}

// Convert earthquake list to Flutter Map markers
List<Marker> earthquakesToMarkers(
    List<Earthquake> earthquakes, BuildContext context) {
  return earthquakes.map((eq) {
    Color color;
    if (eq.magnitude >= 5.0) {
      color = Colors.red;
    } else if (eq.magnitude >= 3.0) {
      color = Colors.orange;
    } else {
      color = Colors.yellow;
    }

    return Marker(
      point: eq.location,
      width: 40,
      height: 40,
      child: GestureDetector(
        onTap: () {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text("Earthquake Info"),
              content: Text(
                  "Place: ${eq.place}\nMagnitude: ${eq.magnitude}\nTime: ${eq.time}"),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text("Close"),
                ),
              ],
            ),
          );
        },
        child: Icon(Icons.warning, color: color, size: 40),
      ),
    );
  }).toList();
}