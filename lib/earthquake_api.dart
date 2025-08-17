//earthquake_api.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter/material.dart';
// 範例：抓 USGS 一天內地震
Future<List<Marker>> fetchEarthquakes() async {
  final url = Uri.parse(
      'https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/all_day.geojson');

  final response = await http.get(url);

  if (response.statusCode == 200) {
    final data = json.decode(response.body);
    final features = data['features'] as List;

    return features.map((f) {
      final coords = f['geometry']['coordinates']; // [lon, lat, depth]
      final lat = coords[1];
      final lon = coords[0];
      return Marker(
        point: LatLng(lat, lon),
        width: 40,
        height: 40,
        child: const Icon(Icons.warning, color: Colors.orange, size: 40),
      );
    }).toList();
  } else {
    throw Exception('API 請求失敗');
  }
}
