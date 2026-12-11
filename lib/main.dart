import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/catalog.dart';
import 'data/gbif.dart';
import 'data/profiles.dart';
import 'pages/login_page.dart';
import 'data/reminder_store.dart';
import 'models/plant.dart';
import 'pages/home_page.dart';
import 'theme.dart';

void main() => runApp(const PlantPedia());

class PlantPedia extends StatefulWidget {
  const PlantPedia({
    super.key,
    this.isUas =
        const String.fromEnvironment('EDISI', defaultValue: 'UAS') != 'UTS',
    this.catalog,
    this.gbif,
    this.reminders,
    this.profiles,
    this.accountsEnabled = true,
  });

  final bool isUas;
  final Future<List<Plant>> Function()? catalog;
  final GbifRepository? gbif;
  final ReminderStore? reminders;
  final Profiles? profiles;
  final bool accountsEnabled;

  @override
  State<PlantPedia> createState() => _PlantPediaState();
}

class _PlantPediaState extends State<PlantPedia> {
  late final gbif =
      widget.gbif ?? GbifRepository(enabled: widget.isUas && !kIsWeb);
  late final reminders =
      widget.reminders ?? AndroidReminderStore.platformDefault();
  late final lightTheme = buildTheme(Brightness.light);
  late final darkTheme = buildTheme(Brightness.dark);

  late final accounts = widget.profiles ?? Profiles(DeviceProfileStorage());
  late var profileBoot = Future.sync(accounts.open);
  Profile? profile;

  @override
  void dispose() {
    profile?.dispose();
    super.dispose();
  }

  Widget _home() => HomePage(
        key: ValueKey(profile?.email),
        load: _load,
        isUas: widget.isUas,
        gbif: gbif,
        reminders: profile == null
            ? reminders
            : ScopedReminderStore(
                reminders,
                profile!.reminderScope,
                includeLegacy: profile!.ownsLegacyReminders,
              ),
        profile: profile,
        onLogout: profile == null
            ? null
            : () {
                final old = profile;
                setState(() => profile = null);
                old?.dispose();
              },
      );

  Widget _gate() {
    if (!widget.isUas || !widget.accountsEnabled || profile != null)
      return _home();
    return FutureBuilder<void>(
        future: profileBoot,
        builder: (_, result) {
          if (result.connectionState != ConnectionState.done) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }
          if (result.hasError)
            return Scaffold(
                body: Center(
                    child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Penyimpanan akun belum bisa dibuka.'),
                FilledButton(
                    onPressed: () => setState(
                        () => profileBoot = Future.sync(accounts.open)),
                    child: const Text('Coba lagi')),
              ]),
            )));
          return LoginPage(
              profiles: accounts,
              onLogin: (value) => setState(() => profile = value));
        });
  }

  Future<List<Plant>> _load() async => widget.catalog != null
      ? widget.catalog!()
      : decodePlants(await rootBundle.loadString('assets/plants.json'));

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'PlantPedia',
        debugShowCheckedModeBanner: false,
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: ThemeMode.system,
        home: _gate(),
      );
}
