import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'providers/akun_provider.dart';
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
class JenjangApp extends StatelessWidget {
  final PenyediaLayanan penyediaLayanan;
  final TemaProvider temaProvider;

  const JenjangApp({
    super.key,
    required this.penyediaLayanan,
    required this.temaProvider,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<PenyediaLayanan>.value(value: penyediaLayanan),
        ChangeNotifierProvider<TemaProvider>.value(value: temaProvider),
        ChangeNotifierProvider<AkunProvider>(
          create: (_) => AkunProvider(penyediaLayanan)..periksaSesi(),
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
            routerConfig: AppRouter.router,
          );
        },
      ),
    );
  }
}
