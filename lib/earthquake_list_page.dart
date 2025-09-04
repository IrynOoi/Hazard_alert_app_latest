// earthquake_list_page.dart
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'featurecollection.dart';

class EarthquakeListPage extends StatelessWidget {
  final List<Feature> features;
  final void Function(LatLng) onSelect;

  const EarthquakeListPage({super.key, required this.features, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    if (features.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text("Earthquake List")),
        body: const Center(child: Text("No earthquake data available.")),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Earthquake List")),
      body: ListView.builder(
        itemCount: features.length,
        itemBuilder: (context, index) {
          final f = features[index];
          final mag = f.properties.mag ?? 0.0;
          final time = DateTime.fromMillisecondsSinceEpoch(f.properties.time).toLocal();

          Color color;
          if (mag >= 5.0) {
            color = Colors.red;
          } else if (mag >= 3.0) {
            color = Colors.orange;
          } else {
            color = Colors.yellow;
          }

          return ListTile(
            leading: Icon(Icons.warning, color: color),
            title: Text(f.properties.place),
            subtitle: Text("Magnitude: $mag\nTime: $time"),
            isThreeLine: true,
            onTap: () => onSelect(LatLng(f.latitude, f.longitude)),
          );
        },
      ),
    );
  }
}
