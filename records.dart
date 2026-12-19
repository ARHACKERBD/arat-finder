import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../common.dart';

const statuses = {'stored': 'জমা আছে', 'partial': 'আংশিক নেওয়া হয়েছে', 'delivered': 'সম্পূর্ণ বুঝিয়ে দেওয়া হয়েছে'};

Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> mine(String col, Map<String, dynamic>? p) {
  final c = db.collection(col);
  final q = p?['role'] == 'owner'
      ? c.where('ownerId', isEqualTo: uid)
      : c.where(Filter.or(Filter('buyerId', isEqualTo: uid), Filter('buyerPhone', isEqualTo: p?['phone'] ?? 'none')));
  return q.snapshots().map((s) {
    final l = s.docs.toList();
    l.sort((a, b) => '${b['date']}'.compareTo('${a['date']}'));
    return l;
  });
}

class RecordsScreen extends StatefulWidget {
  const RecordsScreen({super.key});
  @override
  State<RecordsScreen> createState() => _R();
}

class _R extends State<RecordsScreen> {
  final c = TextEditingController();
  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
        future: myProfile(),
        builder: (ctx, ps) {
          if (!ps.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
          final p = ps.data!;
          final owner = p['role'] == 'owner';
          return Scaffold(
            appBar: AppBar(title: const Text('মালামালের রেকর্ড')),
            floatingActionButton: FloatingActionButton.extended(
              backgroundColor: emerald, foregroundColor: Colors.white,
              onPressed: () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => RecordForm(profile: p))),
              icon: const Icon(Icons.add), label: const Text('নতুন রেকর্ড'),
            ),
            body: Column(children: [
              Padding(padding: const EdgeInsets.all(10), child: TextField(controller: c, onChanged: (_) => setState(() {}), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'মালের নাম / রসিদ নম্বর / ক্রেতা'))),
              Expanded(child: StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
                stream: mine('goods_records', p),
                builder: (ctx, s) {
                  if (s.hasError) return Center(child: Text('ত্রুটি: ${s.error}'));
                  if (!s.hasData) return const Center(child: CircularProgressIndicator());
                  final k = c.text.trim().toLowerCase();
                  final l = s.data!.where((d) => k.isEmpty || [d['goodsName'], d['receiptNo'], d['buyerName'], d['aratName']].any((x) => '$x'.toLowerCase().contains(k))).toList();
                  if (l.isEmpty) return const Center(child: Text('কোনো রেকর্ড নেই'));
                  return ListView(children: l.map((d) => Card(child: ListTile(
                        title: Text('${d['goodsName']} — ${d['quantity']}'),
                        subtitle: Text('${d['aratName']} • রসিদ: ${d['receiptNo']}\n${d['date']} • ${statuses[d['status']] ?? d['status']}'),
                        isThreeLine: true,
                        trailing: owner ? PopupMenuButton<String>(
                          onSelected: (v) async {
                            await d.reference.update({'status': v});
                            final r = await db.collection('receipts').where('receiptNo', isEqualTo: d['receiptNo']).where('ownerId', isEqualTo: uid).get();
                            for (final x in r.docs) { await x.reference.update({'status': v}); }
                          },
                          itemBuilder: (_) => statuses.entries.map((e) => PopupMenuItem(value: e.key, child: Text(e.value))).toList(),
                        ) : null,
                      ))).toList());
                },
              )),
            ]),
          );
        },
      );
}

class RecordForm extends StatefulWidget {
  final Map<String, dynamic> profile;
  const RecordForm({super.key, required this.profile});
  @override
  State<RecordForm> createState() => _RF();
}

class _RF extends State<RecordForm> {
  final f = GlobalKey<FormState>();
  final goods = TextEditingController(), qty = TextEditingController(), buyerName = TextEditingController(), buyerPhone = TextEditingController(), arat = TextEditingController(), receipt = TextEditingController();
  Map<String, dynamic>? myArat;
  String? myAratId;
  bool busy = false;

  bool get owner => widget.profile['role'] == 'owner';

  @override
  void initState() {
    super.initState();
    if (owner) {
      db.collection('arats').where('ownerId', isEqualTo: uid).limit(1).get().then((s) {
        if (s.docs.isNotEmpty) setState(() { myArat = s.docs.first.data(); myAratId = s.docs.first.id; });
      });
    }
  }

  Future<void> save() async {
    if (!f.currentState!.validate()) return;
    if (owner && myArat == null) return toast(context, 'আগে আপনার আড়ৎ যোগ করুন');
    setState(() => busy = true);
    try {
      final now = DateTime.now();
      final rn = owner ? 'R${now.millisecondsSinceEpoch}' : receipt.text.trim();
      final m = {
        'goodsName': goods.text.trim(), 'quantity': qty.text.trim(), 'date': now.toIso8601String().substring(0, 10),
        'receiptNo': rn, 'status': 'stored', 'createdAt': FieldValue.serverTimestamp(),
        'aratName': owner ? myArat!['name'] : arat.text.trim(), 'aratId': owner ? myAratId : '',
        'ownerId': owner ? uid : '',
        'buyerId': owner ? '' : uid,
        'buyerName': owner ? buyerName.text.trim() : widget.profile['name'],
        'buyerPhone': owner ? buyerPhone.text.trim() : widget.profile['phone'],
      };
      final b = db.batch();
      b.set(db.collection('goods_records').doc(), m);
      if (owner) b.set(db.collection('receipts').doc(), m);
      await b.commit();
      if (mounted) { toast(context, owner ? 'রসিদ তৈরি হয়েছে: $rn' : 'সংরক্ষিত'); Navigator.pop(context); }
    } catch (e) {
      if (mounted) toast(context, 'ব্যর্থ: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(owner ? 'মাল জমা ও রসিদ তৈরি' : 'নিজের রেকর্ড যোগ')),
        body: Form(key: f, child: ListView(padding: const EdgeInsets.all(16), children: [
          if (owner) ...[field(buyerName, 'ক্রেতার নাম'), field(buyerPhone, 'ক্রেতার ফোন', v: phoneRule, type: TextInputType.phone)]
          else ...[field(arat, 'আড়তের নাম'), field(receipt, 'রসিদ নম্বর')],
          field(goods, 'মালামালের নাম'),
          field(qty, 'পরিমাণ (যেমন: ১০ বস্তা)'),
          FilledButton(onPressed: busy ? null : save, child: Text(owner ? 'রসিদ তৈরি করুন' : 'সংরক্ষণ করুন')),
        ])),
      );
}

class ReceiptsScreen extends StatefulWidget {
  const ReceiptsScreen({super.key});
  @override
  State<ReceiptsScreen> createState() => _RS();
}

class _RS extends State<ReceiptsScreen> {
  final c = TextEditingController();
  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
        future: myProfile(),
        builder: (ctx, ps) {
          if (!ps.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
          return Scaffold(
            appBar: AppBar(title: const Text('ডিজিটাল রসিদ')),
            body: Column(children: [
              Padding(padding: const EdgeInsets.all(10), child: TextField(controller: c, onChanged: (_) => setState(() {}), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'রসিদ নম্বর দিয়ে খুঁজুন'))),
              Expanded(child: StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
                stream: mine('receipts', ps.data),
                builder: (ctx, s) {
                  if (!s.hasData) return const Center(child: CircularProgressIndicator());
                  final k = c.text.trim().toLowerCase();
                  final l = s.data!.where((d) => k.isEmpty || '${d['receiptNo']}'.toLowerCase().contains(k)).toList();
                  if (l.isEmpty) return const Center(child: Text('কোনো রসিদ নেই'));
                  return ListView(children: l.map((d) => Card(child: ListTile(
                        leading: const Icon(Icons.receipt_long, color: emerald),
                        title: Text('রসিদ: ${d['receiptNo']}'),
                        subtitle: Text('${d['aratName']}\nক্রেতা: ${d['buyerName']} (${d['buyerPhone']})\n${d['goodsName']} — ${d['quantity']}\nতারিখ: ${d['date']} • ${statuses[d['status']] ?? d['status']}'),
                        isThreeLine: true,
                      ))).toList());
                },
              )),
            ]),
          );
        },
      );
}
