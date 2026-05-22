import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

class Bai34MapScreen extends StatefulWidget {
  const Bai34MapScreen({super.key});

  @override
  State<Bai34MapScreen> createState() => _Bai34MapScreenState();
}

class _Bai34MapScreenState extends State<Bai34MapScreen> {
  final Completer<GoogleMapController> _controller = Completer();

  final TextEditingController _startController =
      TextEditingController(text: "10.8231,106.6297");

  final TextEditingController _endController = TextEditingController();

  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};

  LatLng? _startLatLng;
  LatLng? _endLatLng;

  double distanceKm = 0;

  static const LatLng huit = LatLng(10.8231, 106.6297);

  static const CameraPosition _initialPosition = CameraPosition(
    target: huit,
    zoom: 16,
  );

  @override
  void initState() {
    super.initState();

    _startLatLng = huit;

    _markers.add(
      const Marker(
        markerId: MarkerId("HUIT"),
        position: huit,
        infoWindow: InfoWindow(
          title: "HUIT - Đại học Công Thương TP.HCM",
        ),
      ),
    );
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

  Future<void> _getCurrentLocationAsDestination() async {
    bool serviceEnabled =
        await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) return;

    LocationPermission permission =
        await Geolocator.requestPermission();

    if (permission == LocationPermission.denied) return;

    Position position =
        await Geolocator.getCurrentPosition();

    _endController.text =
        "${position.latitude},${position.longitude}";
  }

  Future<void> _findRoute() async {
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
        const SnackBar(
          content: Text("Nhập đúng dạng: 10.8231,106.6297"),
        ),
      );
      return;
    }

    distanceKm = Geolocator.distanceBetween(
          _startLatLng!.latitude,
          _startLatLng!.longitude,
          _endLatLng!.latitude,
          _endLatLng!.longitude,
        ) /
        1000;

    setState(() {
      _markers.clear();
      _polylines.clear();

      _addMarker(_startLatLng!, "Xuất phát");
      _addMarker(_endLatLng!, "Đích đến");

      _polylines.add(
        Polyline(
          polylineId: const PolylineId("route"),
          points: [_startLatLng!, _endLatLng!],
          color: Colors.blue,
          width: 5,
        ),
      );
    });

    _moveCamera(_startLatLng!);
  }

  void _onMapTap(LatLng position) {
    setState(() {
      _endLatLng = position;

      _endController.text =
          "${position.latitude},${position.longitude}";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Bài 3 - 4"),
      ),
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
                  decoration: const InputDecoration(
                    labelText: "Điểm đích",
                  ),
                ),

                const SizedBox(height: 10),

                ElevatedButton(
                  onPressed: _findRoute,
                  child: const Text("Tìm đường"),
                ),

                const SizedBox(height: 10),

                ElevatedButton(
                  onPressed:
                      _getCurrentLocationAsDestination,
                  child: const Text(
                    "Lấy vị trí hiện tại làm đích",
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  "Khoảng cách: ${distanceKm.toStringAsFixed(2)} km",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: GoogleMap(
              initialCameraPosition: _initialPosition,
              markers: _markers,
              polylines: _polylines,

              onTap: _onMapTap,

              onMapCreated:
                  (GoogleMapController controller) {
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