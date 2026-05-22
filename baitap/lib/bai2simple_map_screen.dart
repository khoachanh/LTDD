import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class SimpleMapScreen extends StatefulWidget {
  const SimpleMapScreen({super.key});

  @override
  State<SimpleMapScreen> createState() => _SimpleMapScreenState();
}

class _SimpleMapScreenState extends State<SimpleMapScreen> {
  final Completer<GoogleMapController> _controller = Completer();

  final TextEditingController _startController =
      TextEditingController(text: "10.8231,106.6297");
  final TextEditingController _endController = TextEditingController();

  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};

  LatLng? _startLatLng;
  LatLng? _endLatLng;

  static const LatLng huit = LatLng(10.8231, 106.6297);

  @override
  void initState() {
    super.initState();

    _markers.add(
      const Marker(
        markerId: MarkerId("HUIT"),
        position: huit,
        infoWindow: InfoWindow(title: "HUIT - Đại học Công Thương TP.HCM"),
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
        const SnackBar(content: Text("Nhập đúng dạng: 10.8231,106.6297")),
      );
      return;
    }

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Bài 2 - Tìm đường"),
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
                    labelText: "Điểm xuất phát (lat,lng)",
                  ),
                ),
                TextField(
                  controller: _endController,
                  decoration: const InputDecoration(
                    labelText: "Điểm đích (lat,lng)",
                  ),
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
              initialCameraPosition: const CameraPosition(
                target: huit,
                zoom: 16,
              ),
              markers: _markers,
              polylines: _polylines,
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