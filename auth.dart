import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../common.dart';

class AuthScreen extends StatefulWidget {
  final String role; // buyer | owner
  const AuthScreen({super.key, required this.role});
  @override
  State<AuthScreen> createState() => _S();
}

class _S extends State<AuthScreen> {
  final f = GlobalKey<FormState>();
  final name = TextEditingController(), phone = TextEditingController(), email = TextEditingController(), pass = TextEditingController();
  bool register = false, busy = false;

  Future<void> go() async {
    if (!f.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final a = FirebaseAuth.instance;
      if (register) {
        final cr = await a.createUserWithEmailAndPassword(email: email.text.trim(), password: pass.text);
        await db.collection('users').doc(cr.user!.uid).set({
          'name': name.text.trim(), 'phone': phone.text.trim(), 'email': email.text.trim(),
          'role': widget.role, 'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        await a.signInWithEmailAndPassword(email: email.text.trim(), password: pass.text);
      }
      if (mounted) Navigator.pop(context, true);
    } on FirebaseAuthException catch (e) {
      if (mounted) toast(context, 'ব্যর্থ হয়েছে: ${e.message}');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget.role == 'owner';
    return Scaffold(
      appBar: AppBar(title: Text(owner ? 'আড়ৎ মালিক লগইন' : 'ক্রেতা লগইন')),
      body: Form(
        key: f,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text(register ? 'নতুন অ্যাকাউন্ট খুলুন' : 'লগইন করুন', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: navy)),
          const SizedBox(height: 16),
          if (register) ...[field(name, 'আপনার নাম'), field(phone, 'মোবাইল নম্বর', v: phoneRule, type: TextInputType.phone)],
          field(email, 'ইমেইল', type: TextInputType.emailAddress, v: (v) => (v ?? '').contains('@') ? null : 'সঠিক ইমেইল দিন'),
          field(pass, 'পাসওয়ার্ড (কমপক্ষে ৬ অক্ষর)', obscure: true, v: (v) => (v ?? '').length < 6 ? 'কমপক্ষে ৬ অক্ষর' : null),
          FilledButton(onPressed: busy ? null : go, child: Text(register ? 'রেজিস্ট্রেশন করুন' : 'লগইন')),
          TextButton(onPressed: () => setState(() => register = !register), child: Text(register ? 'আগে থেকেই অ্যাকাউন্ট আছে? লগইন' : 'নতুন? রেজিস্ট্রেশন করুন')),
        ]),
      ),
    );
  }
}
