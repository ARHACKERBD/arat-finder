import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../common.dart';

class AratListScreen extends StatefulWidget {
  final String initialQuery;
  const AratListScreen({super.key, this.initialQuery = ''});
  @override
  State<AratListScreen> createState() => _L();
}

class _L extends State<AratListScreen> {
  late final c = TextEditingController(text: widget.initialQuery);
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('আড়ৎ তালিকা')),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(controller: c, onChanged: (_) => setState(() {}), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'নাম / নম্বর / মালিক / ফোন')),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db.collection('arats').where('status', isEqualTo: 'approved').limit(500).snapshots(),
              builder: (ctx, s) {
                if (s.hasError) return Center(child: Text('ত্রুটি: ${s.error}'));
                if (!s.hasData) return const Center(child: CircularProgressIndicator());
                final k = c.text.trim().toLowerCase();
                final docs = s.data!.docs.where((d) {
                  final m = d.data();
                  return k.isEmpty || [m['name'], m['aratId'], m['shop'], m['ownerName'], m['ownerPhone']].any((x) => '$x'.toLowerCase().contains(k));
                }).toList();
                if (docs.isEmpty) return const Center(child: Text('কোনো আড়ৎ পাওয়া যায়নি'));
                return ListView(children: docs.map((d) => aratTile(ctx, d)).toList());
              },
            ),
          ),
        ]),
      );
}

Widget aratTile(BuildContext ctx, DocumentSnapshot<Map<String, dynamic>> d) {
  final m = d.data()!;
  return ListTile(
    leading: CircleAvatar(backgroundColor: emerald, backgroundImage: (m['photoUrl'] ?? '') != '' ? NetworkImage(m['photoUrl']) : null, child: (m['photoUrl'] ?? '') == '' ? const Icon(Icons.store, color: Colors.white) : null),
    title: Row(children: [Flexible(child: Text(m['name'] ?? '')), if (m['verified'] == true) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.verified, color: emerald, size: 18))]),
    subtitle: Text('${m['aratId']} • ${m['ownerName']} • ${m['market']}'),
    onTap: () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => AratDetailScreen(id: d.id))),
  );
}

class AratDetailScreen extends StatelessWidget {
  final String id;
  const AratDetailScreen({super.key, required this.id});

  Future<void> fav(BuildContext c, Map<String, dynamic> m) async {
    if (uid == null) return toast(c, 'আগে লগইন করুন');
    await db.collection('favorites').doc('${uid}_$id').set({'userId': uid, 'aratId': id, 'aratName': m['name'], 'createdAt': FieldValue.serverTimestamp()});
    if (c.mounted) toast(c, 'প্রিয় তালিকায় যোগ হয়েছে');
  }

  Future<void> report(BuildContext c) async {
    if (uid == null) return toast(c, 'আগে লগইন করুন');
    final t = TextEditingController();
    final ok = await showDialog<bool>(context: c, builder: (_) => AlertDialog(
      title: const Text('অভিযোগ জানান'),
      content: TextField(controller: t, maxLines: 3, decoration: const InputDecoration(hintText: 'সমস্যা লিখুন')),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('বাতিল')), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('জমা দিন'))],
    ));
    if (ok == true && t.text.trim().isNotEmpty) {
      await db.collection('complaints').add({'aratId': id, 'userId': uid, 'reason': t.text.trim(), 'status': 'open', 'createdAt': FieldValue.serverTimestamp()});
      if (c.mounted) toast(c, 'অভিযোগ জমা হয়েছে');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('আড়ৎ বিবরণ')),
        body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: db.collection('arats').doc(id).get(),
          builder: (c, s) {
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final m = s.data!.data();
            if (m == null) return const Center(child: Text('পাওয়া যায়নি'));
            Widget row(String k, String v) => ListTile(dense: true, title: Text(k, style: const TextStyle(color: Colors.grey)), subtitle: Text(v, style: const TextStyle(fontSize: 16)));
            final hasLoc = m['lat'] != null && m['lng'] != null;
            return ListView(children: [
              if ((m['photoUrl'] ?? '') != '') Image.network(m['photoUrl'], height: 200, fit: BoxFit.cover),
              ListTile(title: Text(m['name'] ?? '', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), trailing: m['verified'] == true ? const Chip(label: Text('যাচাইকৃত'), avatar: Icon(Icons.verified, color: emerald)) : null),
              row('আড়ৎ আইডি', '${m['aratId']}'), row('মালিক', '${m['ownerName']}'), row('ফোন', '${m['ownerPhone']}'),
              row('মার্কেট', '${m['market']}'), row('ভবন', '${m['building']}'), row('তলা', '${m['floor']}'), row('দোকান নম্বর', '${m['shop']}'), row('ঠিকানা', '${m['address']}'),
              Padding(padding: const EdgeInsets.all(12), child: Column(children: [
                FilledButton.icon(onPressed: () => callPhone('${m['ownerPhone']}'), icon: const Icon(Icons.call), label: const Text('মালিককে কল করুন')),
                const SizedBox(height: 8),
                if (hasLoc) ...[
                  OutlinedButton.icon(onPressed: () => openMap(m['lat'], m['lng']), icon: const Icon(Icons.map), label: const Text('গুগল ম্যাপে দেখুন')),
                  OutlinedButton.icon(onPressed: () => openDirections(m['lat'], m['lng']), icon: const Icon(Icons.directions), label: const Text('দিকনির্দেশনা')),
                ],
                OutlinedButton.icon(onPressed: () => fav(context, m), icon: const Icon(Icons.favorite_border), label: const Text('প্রিয় তালিকায় রাখুন')),
                TextButton.icon(onPressed: () => report(context), icon: const Icon(Icons.flag), label: const Text('অভিযোগ জানান')),
              ])),
            ]);
          },
        ),
      );
}

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('প্রিয় আড়ৎ')),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('favorites').where('userId', isEqualTo: uid).snapshots(),
          builder: (c, s) {
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            if (s.data!.docs.isEmpty) return const Center(child: Text('কোনো প্রিয় আড়ৎ নেই'));
            return ListView(children: s.data!.docs.map((d) => ListTile(
                  leading: const Icon(Icons.favorite, color: Colors.red),
                  title: Text('${d['aratName']}'),
                  trailing: IconButton(icon: const Icon(Icons.delete), onPressed: () => d.reference.delete()),
                  onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => AratDetailScreen(id: d['aratId']))),
                )).toList());
          },
        ),
      );
}

class MapPicker extends StatefulWidget {
  final LatLng start;
  const MapPicker({super.key, required this.start});
  @override
  State<MapPicker> createState() => _MP();
}

class _MP extends State<MapPicker> {
  late LatLng p = widget.start;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('ম্যাপে আপনার আড়ৎ চিহ্নিত করুন'), actions: [TextButton(onPressed: () => Navigator.pop(context, p), child: const Text('নিশ্চিত', style: TextStyle(color: Colors.white)))]),
        body: GoogleMap(
          initialCameraPosition: CameraPosition(target: p, zoom: 16),
          onTap: (l) => setState(() => p = l),
          markers: {Marker(markerId: const MarkerId('p'), position: p)},
        ),
      );
}

class AratFormScreen extends StatefulWidget {
  final String? id;
  final Map<String, dynamic>? data;
  const AratFormScreen({super.key, this.id, this.data});
  @override
  State<AratFormScreen> createState() => _F();
}

class _F extends State<AratFormScreen> {
  final f = GlobalKey<FormState>();
  final keys = ['name', 'ownerName', 'ownerPhone', 'market', 'building', 'floor', 'shop', 'address'];
  final labels = ['আড়তের নাম', 'মালিকের নাম', 'মালিকের ফোন', 'মার্কেটের নাম', 'ভবনের নাম', 'তলা', 'দোকান নম্বর', 'ঠিকানা'];
  late final cs = {for (final k in keys) k: TextEditingController(text: '${widget.data?[k] ?? ''}')};
  LatLng? loc;
  File? img;
  String photoUrl = '';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final d = widget.data;
    if (d?['lat'] != null) loc = LatLng((d!['lat'] as num).toDouble(), (d['lng'] as num).toDouble());
    photoUrl = '${d?['photoUrl'] ?? ''}';
  }

  Future<void> save() async {
    if (!f.currentState!.validate()) return;
    if (loc == null) return toast(context, 'ম্যাপে লোকেশন নির্বাচন করুন');
    setState(() => busy = true);
    try {
      if (img != null) {
        final ref = FirebaseStorage.instance.ref('arats/$uid/${DateTime.now().millisecondsSinceEpoch}.jpg');
        await ref.putFile(img!);
        photoUrl = await ref.getDownloadURL();
      }
      final m = {for (final k in keys) k: cs[k]!.text.trim(), 'lat': loc!.latitude, 'lng': loc!.longitude, 'photoUrl': photoUrl};
      if (widget.id == null) {
        final ms = DateTime.now().millisecondsSinceEpoch.toString();
        await db.collection('arats').add({...m, 'aratId': 'ARAT-${ms.substring(ms.length - 6)}', 'ownerId': uid, 'verified': false, 'status': 'pending', 'createdAt': FieldValue.serverTimestamp()});
      } else {
        await db.collection('arats').doc(widget.id).update(m);
      }
      if (mounted) {
        toast(context, widget.id == null ? 'জমা হয়েছে। অ্যাডমিনের অনুমোদনের অপেক্ষা করুন' : 'আপডেট হয়েছে');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) toast(context, 'ব্যর্থ: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.id == null ? 'নতুন আড়ৎ যোগ করুন' : 'আড়ৎ সম্পাদনা')),
        body: Form(
          key: f,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            for (var i = 0; i < keys.length; i++) field(cs[keys[i]]!, labels[i], v: keys[i] == 'ownerPhone' ? phoneRule : required, type: keys[i] == 'ownerPhone' ? TextInputType.phone : null),
            OutlinedButton.icon(
              onPressed: () async {
                final r = await Navigator.push<LatLng>(context, MaterialPageRoute(builder: (_) => MapPicker(start: loc ?? const LatLng(24.2000, 89.6000))));
                if (r != null) setState(() => loc = r);
              },
              icon: const Icon(Icons.pin_drop),
              label: Text(loc == null ? 'ম্যাপে লোকেশন দিন' : 'লোকেশন: ${loc!.latitude.toStringAsFixed(5)}, ${loc!.longitude.toStringAsFixed(5)}'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1280, imageQuality: 80);
                if (x != null) setState(() => img = File(x.path));
              },
              icon: const Icon(Icons.photo),
              label: Text(img == null ? 'আড়তের ছবি বাছুন' : 'ছবি বাছাই হয়েছে'),
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: busy ? null : save, child: Text(busy ? 'অপেক্ষা করুন...' : 'সংরক্ষণ করুন')),
          ]),
        ),
      );
}
