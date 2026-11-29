import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/tema_provider.dart';
import 'logo_jenjang.dart';

/// Kerangka navigasi responsif untuk pengguna:
/// memakai NavigationBar di ponsel dan NavigationRail di layar lebar (Chrome).
class KerangkaNavigasi extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const KerangkaNavigasi({
    super.key,
    required this.navigationShell,
  });

  static const List<({String label, IconData ikon, IconData ikonAktif})>
      _tujuan = [
    (
      label: 'Beranda',
      ikon: Icons.home_outlined,
      ikonAktif: Icons.home_rounded,
    ),
    (
      label: 'Karier',
      ikon: Icons.work_outline_rounded,
      ikonAktif: Icons.work_rounded,
    ),
    (
      label: 'Analisis',
      ikon: Icons.analytics_outlined,
      ikonAktif: Icons.analytics_rounded,
    ),
    (
      label: 'Roadmap',
      ikon: Icons.map_outlined,
      ikonAktif: Icons.map_rounded,
    ),
    (
      label: 'Bukti',
      ikon: Icons.folder_outlined,
      ikonAktif: Icons.folder_rounded,
    ),
  ];

  void _pindahTab(int indeks) {
    navigationShell.goBranch(
      indeks,
      initialLocation: indeks == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final temaProvider = context.watch<TemaProvider>();
    final lebar = MediaQuery.sizeOf(context).width;
    final apakahLayarLebar = lebar >= 720;

    final appBar = AppBar(
      title: const LogoJenjang(),
      actions: [
        IconButton(
          tooltip: temaProvider.apakahGelap
              ? 'Ganti ke mode terang'
              : 'Ganti ke mode gelap',
          onPressed: () =>
              temaProvider.aturModeGelap(!temaProvider.apakahGelap),
          icon: Icon(
            temaProvider.apakahGelap
                ? Icons.light_mode_rounded
                : Icons.dark_mode_rounded,
          ),
        ),
        IconButton(
          tooltip: 'Profil dan pengaturan',
          onPressed: () => context.push('/profil'),
          icon: const Icon(Icons.account_circle_outlined),
        ),
        const SizedBox(width: 8),
      ],
    );

    if (apakahLayarLebar) {
      return Scaffold(
        appBar: appBar,
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _pindahTab,
              labelType: NavigationRailLabelType.all,
              destinations: _tujuan
                  .map(
                    (t) => NavigationRailDestination(
                      icon: Icon(t.ikon),
                      selectedIcon: Icon(t.ikonAktif),
                      label: Text(t.label),
                    ),
                  )
                  .toList(),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: appBar,
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _pindahTab,
        destinations: _tujuan
            .map(
              (t) => NavigationDestination(
                icon: Icon(t.ikon),
                selectedIcon: Icon(t.ikonAktif),
                label: t.label,
              ),
            )
            .toList(),
      ),
    );
  }
}
