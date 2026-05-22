import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class RouteFinderScreen extends StatefulWidget {
  const RouteFinderScreen({super.key});

  @override
  State<RouteFinderScreen> createState() => _RouteFinderScreenState();
}

class _RouteFinderScreenState extends State<RouteFinderScreen> {
  final Completer<GoogleMapController> _controller = Completer();

  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};

  final TextEditingController _startController = TextEditingController();
  final TextEditingController _endController = TextEditingController();

  LatLng? _startLatLng;
  LatLng? _endLatLng;

  static const CameraPosition _initialPosition = CameraPosition(
    target: LatLng(10.8231, 106.6297),
    zoom: 16,
  );

  @override
  void initState() {
    super.initState();

    _startLatLng = const LatLng(10.8231, 106.6297);

    _startController.text = "10.8231,106.6297";

    _markers.add(
      const Marker(
        markerId: MarkerId("HUIT"),
        position: LatLng(10.8231, 106.6297),
        infoWindow: InfoWindow(title: "HUIT - Đại học Công Thương TP.HCM"),
      ),
    );
  }

  Future<void> _getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      return;
    }

    LocationPermission permission = await Geolocator.requestPermission();

    if (permission == LocationPermission.denied) {
      return;
    }

    Position position = await Geolocator.getCurrentPosition();

    setState(() {
      _startLatLng = LatLng(position.latitude, position.longitude);
      _markers.clear();
      _addMarker(_startLatLng!, "Vị trí hiện tại");
      _startController.text = "${position.latitude},${position.longitude}";
    });

    _moveCamera(_startLatLng!);
  }

  void _addMarker(LatLng position, String title) {
    _markers.add(
      Marker(
        markerId: MarkerId(title),
        position: position,
        infoWindow: InfoWindow(title: title),
      ),
    );
  }

  Future<void> _moveCamera(LatLng position) async {
    final GoogleMapController controller = await _controller.future;

    controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: position, zoom: 14),
      ),
    );
  }

  Future<void> _findRoute() async {
    if (_startController.text.isEmpty || _endController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Nhập đủ 2 vị trí")));
      return;
    }

    try {
      List<String> start = _startController.text.split(',');
      List<String> end = _endController.text.split(',');

      _startLatLng = LatLng(
        double.parse(start[0].trim()),
        double.parse(start[1].trim()),
      );

      _endLatLng = LatLng(
        double.parse(end[0].trim()),
        double.parse(end[1].trim()),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Nhập đúng dạng: 10.7769,106.7009")),
      );
      return;
    }

    String apiKey = "AIzaSyCzIH0obaxUt_FUx_9vuiZH9MM-XPbuzNY";

    String url =
        "https://maps.googleapis.com/maps/api/directions/json?"
        "origin=${_startLatLng!.latitude},${_startLatLng!.longitude}"
        "&destination=${_endLatLng!.latitude},${_endLatLng!.longitude}"
        "&mode=driving"
        "&key=$apiKey";

    final response = await http.get(Uri.parse(url));

    Map<String, dynamic> data = jsonDecode(response.body);

    print("DIRECTIONS DATA: $data");

    if (data['status'] != 'OK') {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Lỗi API: ${data['status']}")));
      return;
    }

    String points = data['routes'][0]['overview_polyline']['points'];
    List<LatLng> polylinePoints = _decodePolyline(points);

    setState(() {
      _markers.clear();
      _polylines.clear();

      _addMarker(_startLatLng!, "Xuất phát");
      _addMarker(_endLatLng!, "Đích đến");

      _polylines.add(
        Polyline(
          polylineId: const PolylineId("route"),
          points: polylinePoints,
          color: Colors.blue,
          width: 5,
        ),
      );
    });

    _moveCamera(_startLatLng!);
  }

  List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> points = [];

    int index = 0;
    int len = encoded.length;

    int lat = 0;
    int lng = 0;

    while (index < len) {
      int b;
      int shift = 0;
      int result = 0;

      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);

      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;

      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);

      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }

    return points;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Google Maps")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                TextField(
                  controller: _startController,
                  decoration: const InputDecoration(
                    labelText: "Điểm xuất phát",
                  ),
                ),
                TextField(
                  controller: _endController,
                  decoration: const InputDecoration(labelText: "Điểm đích"),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: _findRoute,
                  child: const Text("Tìm đường"),
                ),
              ],
            ),
          ),
          Expanded(
            child: GoogleMap(
              initialCameraPosition: _initialPosition,
              markers: _markers,
              polylines: _polylines,
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              onMapCreated: (GoogleMapController controller) {
                if (!_controller.isCompleted) {
                  _controller.complete(controller);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
