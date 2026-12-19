import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../common.dart';
import 'arats.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(title: const Text('অ্যাডমিন ড্যাশবোর্ড'), bottom: const TabBar(labelColor: Colors.white, unselectedLabelColor: Colors.white70, tabs: [Tab(text: 'অপেক্ষমাণ'), Tab(text: 'সব আড়ৎ'), Tab(text: 'অভিযোগ')])),
          body: TabBarView(children: [
            aratList(db.collection('arats').where('status', isEqualTo: 'pending')),
            aratList(db.collection('arats')),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db.collection('complaints').snapshots(),
              builder: (c, s) {
                if (!s.hasData) return const Center(child: CircularProgressIndicator());
                if (s.data!.docs.isEmpty) return const Center(child: Text('কোনো অভিযোগ নেই'));
                return ListView(children: s.data!.docs.map((d) => ListTile(
                      title: Text('${d['reason']}'),
                      subtitle: Text('আড়ৎ: ${d['aratId']} • ${d['status']}'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(icon: const Icon(Icons.open_in_new), onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => AratDetailScreen(id: d['aratId'])))),
                        IconButton(icon: const Icon(Icons.check, color: emerald), onPressed: () => d.reference.update({'status': 'resolved'})),
                      ]),
                    )).toList());
              },
            ),
          ]),
        ),
      );

  Widget aratList(Query<Map<String, dynamic>> q) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: q.snapshots(),
        builder: (c, s) {
          if (!s.hasData) return const Center(child: CircularProgressIndicator());
          if (s.data!.docs.isEmpty) return const Center(child: Text('কিছু নেই'));
          return ListView(children: s.data!.docs.map((d) {
            final m = d.data();
            return Card(child: ListTile(
              title: Text('${m['name']} (${m['status']})'),
              subtitle: Text('${m['ownerName']} • ${m['ownerPhone']}\n${m['market']} • ${m['aratId']}'),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'approve') { await d.reference.update({'status': 'approved'}); }
                  if (v == 'verify') { await d.reference.update({'verified': !(m['verified'] == true), 'status': 'approved'}); }
                  if (v == 'reject') { await d.reference.update({'status': 'rejected'}); }
                  if (v == 'edit' && c.mounted) { Navigator.push(c, MaterialPageRoute(builder: (_) => AratFormScreen(id: d.id, data: m))); }
                  if (v == 'delete') { await d.reference.delete(); }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'approve', child: Text('অনুমোদন')),
                  PopupMenuItem(value: 'verify', child: Text('যাচাইকৃত চিহ্ন দিন/সরান')),
                  PopupMenuItem(value: 'edit', child: Text('লোকেশন/তথ্য সংশোধন')),
                  PopupMenuItem(value: 'reject', child: Text('বাতিল')),
                  PopupMenuItem(value: 'delete', child: Text('মুছে ফেলুন')),
                ],
              ),
            ));
          }).toList());
        },
      );
}
