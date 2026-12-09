import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'providers/admin_provider.dart';
import 'providers/akun_provider.dart';
import 'providers/bukti_provider.dart';
import 'providers/karier_provider.dart';
import 'providers/penilaian_provider.dart';
import 'providers/roadmap_provider.dart';
import 'providers/tema_provider.dart';
import 'services/penyedia_layanan.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final penyediaLayanan = await PenyediaLayanan.inisialisasi();
  final temaProvider = TemaProvider();
  await temaProvider.muatPreferensi();

  runApp(
    JenjangApp(
      penyediaLayanan: penyediaLayanan,
      temaProvider: temaProvider,
    ),
  );
}

/// Akar widget aplikasi Jenjang dengan konfigurasi Provider, tema, dan rute.
class JenjangApp extends StatefulWidget {
  final PenyediaLayanan penyediaLayanan;
  final TemaProvider temaProvider;

  const JenjangApp({
    super.key,
    required this.penyediaLayanan,
    required this.temaProvider,
  });

  @override
  State<JenjangApp> createState() => _JenjangAppState();
}

class _JenjangAppState extends State<JenjangApp> {
  late final AkunProvider _akunProvider;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _akunProvider = AkunProvider(widget.penyediaLayanan)..periksaSesi();
    _router = AppRouter.buatRouter(_akunProvider);
  }

  @override
  void dispose() {
    _router.dispose();
    _akunProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<PenyediaLayanan>.value(value: widget.penyediaLayanan),
        ChangeNotifierProvider<TemaProvider>.value(value: widget.temaProvider),
        ChangeNotifierProvider<AkunProvider>.value(value: _akunProvider),
        ChangeNotifierProvider<KarierProvider>(
          create: (_) => KarierProvider(widget.penyediaLayanan),
        ),
        ChangeNotifierProvider<PenilaianProvider>(
          create: (_) => PenilaianProvider(widget.penyediaLayanan),
        ),
        ChangeNotifierProvider<RoadmapProvider>(
          create: (_) => RoadmapProvider(widget.penyediaLayanan),
        ),
        ChangeNotifierProvider<BuktiProvider>(
          create: (_) => BuktiProvider(widget.penyediaLayanan),
        ),
        ChangeNotifierProvider<AdminProvider>(
          create: (_) => AdminProvider(widget.penyediaLayanan),
        ),
      ],
      child: Consumer<TemaProvider>(
        builder: (context, tema, _) {
          return MaterialApp.router(
            title: 'Jenjang',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.terang,
            darkTheme: AppTheme.gelap,
            themeMode: tema.modeTema,
            routerConfig: _router,
          );
        },
      ),
    );
  }
}
