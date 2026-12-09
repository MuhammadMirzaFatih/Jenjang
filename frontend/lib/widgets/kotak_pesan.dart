import 'package:flutter/material.dart';

/// Kotak pesan status (galat, peringatan, atau informasi) yang memadukan ikon dan teks.
class KotakPesan extends StatelessWidget {
  final String pesan;
  final IconData ikon;
  final Color warna;

  const KotakPesan({
    super.key,
    required this.pesan,
    required this.ikon,
    required this.warna,
  });

  factory KotakPesan.galat(String pesan) {
    return KotakPesan(
      pesan: pesan,
      ikon: Icons.error_outline_rounded,
      warna: const Color(0xFFDC2626),
    );
  }

  factory KotakPesan.info(String pesan, Color warna) {
    return KotakPesan(
      pesan: pesan,
      ikon: Icons.info_outline_rounded,
      warna: warna,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: warna.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, color: warna, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              pesan,
              style: TextStyle(
                color: warna,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
