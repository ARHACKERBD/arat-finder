import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

const emerald = Color(0xFF0B8A5F);
const navy = Color(0xFF14284B);
final db = FirebaseFirestore.instance;

String? get uid => FirebaseAuth.instance.currentUser?.uid;

Future<Map<String, dynamic>?> myProfile() async {
  if (uid == null) return null;
  final d = await db.collection('users').doc(uid).get();
  return d.data();
}

void toast(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

Future<void> openUrl(String u) async =>
    launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);

Future<void> callPhone(String p) => openUrl('tel:$p');

Future<void> openMap(num lat, num lng) =>
    openUrl('https://www.google.com/maps/search/?api=1&query=$lat,$lng');

Future<void> openDirections(num lat, num lng) =>
    openUrl('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');

String? required(String? v) => (v == null || v.trim().isEmpty) ? 'এই ঘরটি পূরণ করুন' : null;
String? phoneRule(String? v) =>
    RegExp(r'^01[3-9]\d{8}$').hasMatch((v ?? '').trim()) ? null : 'সঠিক ১১ সংখ্যার মোবাইল নম্বর দিন';

Widget field(TextEditingController c, String label,
        {String? Function(String?)? v = required, TextInputType? type, int lines = 1, bool obscure = false}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(controller: c, validator: v, keyboardType: type, maxLines: lines, obscureText: obscure, decoration: InputDecoration(labelText: label)),
    );
