import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../common.dart';
import 'arats.dart';

class MapScreen extends StatelessWidget {
  const MapScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('ম্যাপে আড়ৎ')),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('arats').where('status', isEqualTo: 'approved').snapshots(),
          builder: (c, s) {
            final marks = <Marker>{};
            for (final d in s.data?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[]) {
              final m = d.data();
              if (m['lat'] == null) continue;
              marks.add(Marker(
                markerId: MarkerId(d.id),
                position: LatLng((m['lat'] as num).toDouble(), (m['lng'] as num).toDouble()),
                infoWindow: InfoWindow(title: '${m['name']}', snippet: 'বিস্তারিত দেখতে ট্যাপ করুন', onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => AratDetailScreen(id: d.id)))),
              ));
            }
            return GoogleMap(initialCameraPosition: const CameraPosition(target: LatLng(24.2000, 89.6000), zoom: 14), markers: marks, myLocationButtonEnabled: false);
          },
        ),
      );
}
