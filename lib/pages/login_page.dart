import 'package:flutter/material.dart';

import '../data/profiles.dart';
import '../widgets/layout.dart';
import '../widgets/canopy_panel.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.profiles, required this.onLogin});
  final Profiles profiles;
  final ValueChanged<Profile> onLogin;
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool registering = false, busy = false, hidden = true;
  String? error;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      setState(() => error = 'Isi email dan kata sandi.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final profile = await widget.profiles
          .authenticate(email.text, password.text, register: registering);
      if (mounted)
        widget.onLogin(profile);
      else
        profile.dispose();
    } on ProfileException catch (e) {
      if (mounted) setState(() => error = e.message);
    } on Object {
      if (mounted)
        setState(() => error = 'Akun lokal tidak dapat dibuka. Coba lagi.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
        body: PageFrame(width: 470, children: [
      const SizedBox(height: 36),
      const CanopyPanel(
        eyebrow: 'KOLEKSI PRIBADI',
        title: 'PlantPedia',
        description: 'Kenali tanaman. Simpan koleksimu.',
        photoAsset: 'assets/photos/mint.jpg',
      ),
      const SizedBox(height: 25),
      SectionTitle(registering ? 'Buat akun lokal' : 'Masuk ke PlantPedia',
          caption:
              'Akun dan koleksi disimpan pada perangkat atau profil browser ini.'),
      AutofillGroup(
          child: Column(children: [
        TextField(
            controller: email,
            enabled: !busy,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
                labelText: 'Email', prefixIcon: Icon(Icons.mail_outline))),
        const SizedBox(height: 12),
        TextField(
            controller: password,
            enabled: !busy,
            obscureText: hidden,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => submit(),
            decoration: InputDecoration(
                labelText: 'Kata sandi',
                prefixIcon: const Icon(Icons.lock_outline),
                helperText: registering ? 'Minimal 8 karakter' : null,
                suffixIcon: IconButton(
                    tooltip: hidden
                        ? 'Tampilkan kata sandi'
                        : 'Sembunyikan kata sandi',
                    onPressed: () => setState(() => hidden = !hidden),
                    icon: Icon(hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined)))),
      ])),
      if (error != null)
        Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(error!, style: TextStyle(color: colors.error))),
      const SizedBox(height: 16),
      FilledButton(
          onPressed: busy ? null : submit,
          child: Text(busy
              ? 'Memproses…'
              : registering
                  ? 'Daftar'
                  : 'Masuk')),
      TextButton(
          onPressed: busy
              ? null
              : () => setState(() {
                    registering = !registering;
                    password.clear();
                    error = null;
                  }),
          child: Text(registering
              ? 'Sudah punya akun? Masuk'
              : 'Belum punya akun? Daftar')),
    ]));
  }
}
