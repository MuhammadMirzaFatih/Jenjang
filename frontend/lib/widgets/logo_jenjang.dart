import 'package:flutter/material.dart';

/// Logo teks dan ikon resmi aplikasi Jenjang.
class LogoJenjang extends StatelessWidget {
  final double ukuranIkon;
  final double ukuranTeks;

  const LogoJenjang({
    super.key,
    this.ukuranIkon = 26,
    this.ukuranTeks = 20,
  });

  @override
  Widget build(BuildContext context) {
    final skema = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: skema.primary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.stairs_rounded,
            color: skema.onPrimary,
            size: ukuranIkon * 0.75,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'Jenjang',
          style: TextStyle(
            fontSize: ukuranTeks,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: skema.onSurface,
          ),
        ),
      ],
    );
  }
}
