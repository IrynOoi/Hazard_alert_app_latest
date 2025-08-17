// openstreetmap.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_location_marker/flutter_map_location_marker.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:latlong2/latlong.dart';
import 'package:location/location.dart';
import 'package:http/http.dart' as http;

class OpenstreetmapScreen extends StatefulWidget {
  const OpenstreetmapScreen({super.key});

  @override
  State<OpenstreetmapScreen> createState() => _OpenstreetmapScreenState();
}

class _OpenstreetmapScreenState extends State<OpenstreetmapScreen> {
  final MapController _mapController = MapController();
  final Location _location=Location();
  final TextEditingController _locationController=TextEditingController();
  bool isLoading= true;
  LatLng? _currentLocation;
  LatLng?_destination;
  List<LatLng>_route=[];

  @override
  void initState() {
    super.initState();
    _initializeLocation();
  }

// Update this method to handle errors
  Future<void> _initializeLocation() async {
    if (!await _checktheRequestPermissions()) {
      setState(() => isLoading = false);
      return;
    }

    _location.onLocationChanged.listen((LocationData locationData) {
      if (locationData.latitude != null && locationData.longitude != null) {
        setState(() {
          _currentLocation = LatLng(locationData.latitude!, locationData.longitude!);
          isLoading = false;
        });
      }
    }, onError: (e) {
      setState(() => isLoading = false);
      errorMessage("Location error: ${e.toString()}");
    });
  }
  //Method to fetch coordinates for a given location using OpenStreetMap Nomination API
  Future<void>fetchCoordinatesPoint(String location)async
  {
    final url=Uri.parse("https://nominatim.openstreetmap.org/search?q=$location&format=json&limit=1");
    final response =await http.get(url);
    if (response.statusCode==200)
    {
      final data = json.decode(response.body);
      if (data.isNotEmpty)
      {
        //Extract latitude and longitude from API response
        final lat = double.parse(data[0]['lat']);
        final lon = double.parse(data[0]['lon']);
        setState(() {
          _destination=LatLng(lat, lon);
        });
        await fetchRoute();//Fetch the route to destination
      }else {
        errorMessage("Location not found .Please try another search");
      }
    }else{
      errorMessage("Failed to fetch location .Try again later");

    }
  }
  //Method to fetch the route between the current location and the destination using OSRM API
  Future <void > fetchRoute() async{
    if (_currentLocation==null||_destination==null) return;
    final url = Uri.parse(
        "http://router.project-osrm.org/route/v1/driving/"
            "${_currentLocation!.longitude},${_currentLocation!.latitude};"
            "${_destination!.longitude},${_destination!.latitude}"
            "?overview=full&geometries=polyline"

    );
    final response =await http.get(url);
    if(response.statusCode==200)
    {
      final data=json.decode(response.body);
      final geometry =data ['routes'][0]['geometry'];
      _decodePolyline(geometry);//Decode a polyline into a list of coordinates
    }
    else
    {
      errorMessage('Failed to fetch route.Try again later.');

    }

  }

  void _decodePolyline (String encodedPolyline)
  {

    List <PointLatLng>decodedPoints= PolylinePoints.decodePolyline(encodedPolyline);

    setState(() {
      _route=decodedPoints
          .map((point)=>LatLng(point.latitude,point.longitude))
          .toList();


    });
  }

  Future<bool> _checktheRequestPermissions() async {
    if (!await _location.serviceEnabled()) {
      if (!await _location.requestService()) return false;
    }

    var permission = await _location.hasPermission();
    if (permission == PermissionStatus.denied) {
      permission = await _location.requestPermission();
      return permission == PermissionStatus.granted;
    }

    return permission == PermissionStatus.granted;
  }


  List<Marker> _markers = [];
  // final Location _locationService = Location();
  StreamSubscription<LocationData>? _locationSubscription;
  bool _locationServiceEnabled = false;
  bool _permissionGranted = false;

  // Malaysia boundaries
  static final malaysiaBounds = LatLngBounds(
    const LatLng(0.85, 99.5),  // Southwest corner
    const LatLng(7.5, 119.3),  // Northeast corner
  );





  @override
  void dispose() {
    _locationSubscription?.cancel();
    super.dispose();
  }



  void errorMessage(String message)
  {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content:Text(message),
      ),

    );

  }


  Future<void> _userCurrentLocation() async {
    // Check permissions and service
    _locationServiceEnabled = await _location.serviceEnabled();
    if (!_locationServiceEnabled) {
      _locationServiceEnabled = await _location.requestService();
    }

    var permissionStatus = await _location.hasPermission();
    if (permissionStatus == PermissionStatus.denied) {
      permissionStatus = await _location.requestPermission();
    }
    _permissionGranted = permissionStatus == PermissionStatus.granted;

    if (!_locationServiceEnabled || !_permissionGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Location service is unavailable")),
      );
      return;
    }

    // Now safely get current location
    try {
      final locationData = await _location.getLocation();
      if (locationData.latitude != null && locationData.longitude != null) {
        final newLocation = LatLng(locationData.latitude!, locationData.longitude!);
        setState(() {
          _currentLocation = newLocation;
        });
        _mapController.move(newLocation, 15);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to get location: ${e.toString()}")),
      );
    }
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        foregroundColor: Colors.white,
        title: const Text("OpenStreetMap - Malaysia"),
        backgroundColor: Colors.blue,
      ),
      body: SafeArea(
        child: ClipRect(
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentLocation??const LatLng(0,0),
              initialZoom: 6.5,
              minZoom: 6.5,
              maxZoom: 18,
              // Removed cameraConstraint to allow free movement
              onTap: (tapPosition, point) {
                if (malaysiaBounds.contains(point)) {
                  setState(() {
                    _markers = [
                      Marker(
                        point: point,
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.location_on,
                          color: Colors.red,
                          size: 40,
                        ),
                      ),
                    ];
                  });
                } else {
                  // Optionally show message if tapped outside Malaysia
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Markers can only be placed inside Malaysia"),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              ),
              MarkerLayer(markers: _markers),
              CurrentLocationLayer(
                style: LocationMarkerStyle(
                  marker: DefaultLocationMarker(
                    color: Colors.blue,
                    child: const Icon(Icons.location_pin, color: Colors.white),
                  ),
                  markerSize: const Size(35, 35),
                  markerDirection: MarkerDirection.heading,
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding
        (
        padding: const EdgeInsets.only(bottom: 20),
        child: FloatingActionButton
          (
          elevation: 4,
          backgroundColor: Colors.red,
          onPressed: _userCurrentLocation,
          child: const Icon
            (
            Icons.my_location,
            size: 30,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}