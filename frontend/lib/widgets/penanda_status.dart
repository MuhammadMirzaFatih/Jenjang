import 'package:flutter/material.dart';

/// Penanda status yang selalu menggabungkan warna, ikon, dan teks
/// agar mudah dipahami dan aksesibel.
class PenandaStatus extends StatelessWidget {
  final String teks;
  final IconData ikon;
  final Color warna;

  const PenandaStatus({
    super.key,
    required this.teks,
    required this.ikon,
    required this.warna,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: warna.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, size: 14, color: warna),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              teks,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: warna,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
