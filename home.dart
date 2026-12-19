import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../common.dart';
import 'auth.dart';
import 'arats.dart';
import 'map_screen.dart';
import 'records.dart';
import 'admin.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _H();
}

class _H extends State<HomeScreen> {
  final q = TextEditingController();

  Future<bool> needLogin(String role) async {
    if (FirebaseAuth.instance.currentUser != null) return true;
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => AuthScreen(role: role)));
    setState(() {});
    return ok == true;
  }

  void push(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final logged = FirebaseAuth.instance.currentUser != null;
    Widget tile(IconData i, String t, VoidCallback f) => InkWell(
          onTap: f,
          child: Card(
            elevation: 2,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(i, size: 34, color: emerald),
              const SizedBox(height: 8),
              Text(t, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, color: navy)),
            ]),
          ),
        );
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Center(child: Container(
            width: 84, height: 84,
            decoration: const BoxDecoration(color: emerald, shape: BoxShape.circle),
            child: const Icon(Icons.storefront, color: Colors.white, size: 48),
          )),
          const SizedBox(height: 10),
          const Text('শাহজাদপুর আড়ৎ খুঁজুন', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: navy)),
          const Text('Shahjadpur Arat Finder', textAlign: TextAlign.center, style: TextStyle(color: emerald)),
          const SizedBox(height: 16),
          TextField(
            controller: q,
            textInputAction: TextInputAction.search,
            onSubmitted: (v) => push(AratListScreen(initialQuery: v)),
            decoration: InputDecoration(
              hintText: 'আড়ৎ নাম / নম্বর / মালিকের নাম / ফোন',
              prefixIcon: const Icon(Icons.search),
              filled: true, fillColor: Colors.white,
              suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward), onPressed: () => push(AratListScreen(initialQuery: q.text))),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.35, mainAxisSpacing: 8, crossAxisSpacing: 8,
            children: [
              tile(Icons.list_alt, 'আড়ৎ তালিকা', () => push(const AratListScreen())),
              tile(Icons.map, 'ম্যাপে আড়ৎ', () => push(const MapScreen())),
              tile(Icons.inventory_2, 'আমার মালামাল', () async { if (await needLogin('buyer')) push(const RecordsScreen()); }),
              tile(Icons.receipt_long, 'আমার রসিদ', () async { if (await needLogin('buyer')) push(const ReceiptsScreen()); }),
              tile(Icons.add_business, 'নতুন আড়ৎ যোগ', () async { if (await needLogin('owner')) push(const AratFormScreen()); }),
              tile(Icons.favorite, 'প্রিয় আড়ৎ', () async { if (await needLogin('buyer')) push(const FavoritesScreen()); }),
              tile(Icons.person, 'ক্রেতা লগইন', () => push(const AuthScreen(role: 'buyer'))),
              tile(Icons.store, 'আড়ৎ মালিক লগইন', () => push(const AuthScreen(role: 'owner'))),
            ],
          ),
          const SizedBox(height: 12),
          if (logged) ...[
            FutureBuilder<Map<String, dynamic>?>(
              future: myProfile(),
              builder: (c, s) => s.data?['role'] == 'admin'
                  ? FilledButton.icon(onPressed: () => push(const AdminScreen()), icon: const Icon(Icons.admin_panel_settings), label: const Text('অ্যাডমিন ড্যাশবোর্ড'))
                  : const SizedBox(),
            ),
            TextButton(onPressed: () async { await FirebaseAuth.instance.signOut(); setState(() {}); }, child: const Text('লগআউট')),
          ],
        ]),
      ),
    );
  }
}
