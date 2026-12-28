import 'package:flutter/material.dart';

import '../widgets/glass_card.dart';

class GuideView extends StatelessWidget {
  const GuideView({super.key, required this.isLight});

  final bool isLight;

  @override
  Widget build(BuildContext context) {
    final bodyColor =
        isLight ? const Color(0xFF475569) : const Color(0xFFCBD5E1);

    final sections = <Widget>[
      _section(
        icon: Icons.menu_book_rounded,
        color: const Color(0xFFF59E0B),
        title: 'Apa Itu Ketidakseimbangan Arus 3-Phase?',
        child: Text(
          'Ketidakseimbangan arus (current imbalance) terjadi ketika arus listrik yang mengalir pada ketiga fasa R, S, T atau A, B, C tidak bernilai sama. Idealnya pada instalasi 3-phase yang seimbang sempurna, setiap fasa memikul beban yang identik.',
          style: TextStyle(fontSize: 12, height: 1.55, color: bodyColor),
        ),
      ),
      _section(
        icon: Icons.warning_amber_rounded,
        color: const Color(0xFFEF4444),
        title: 'Batas Toleransi yang Diizinkan',
        child: Column(
          children: [
            _threshold(
              'AMAN (< 5%)',
              'Sistem dalam kondisi prima. Kerugian daya pada kabel netral sangat minim.',
              const Color(0xFF10B981),
            ),
            const SizedBox(height: 8),
            _threshold(
              'WASPADA (5% - 10%)',
              'Indikasi beban satu-phase dominan perlu dipindahkan. Periksa pembagian grup beban.',
              const Color(0xFFF59E0B),
            ),
            const SizedBox(height: 8),
            _threshold(
              'KRITIS (> 10%)',
              'Kondisi unbalance tinggi. Evaluasi pembagian beban dan derating peralatan 3-fasa.',
              const Color(0xFFEF4444),
            ),
          ],
        ),
      ),
      _section(
        icon: Icons.trending_up_rounded,
        color: const Color(0xFF0EA5E9),
        title: 'Perbandingan Rumus Perhitungan',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _formula(
              '1. Rumus Selisih Sederhana',
              'Hasil = (Max - Min) / Total',
              'Praktis untuk melihat disparitas tertinggi dan terendah dibanding total arus tiga fasa.',
            ),
            const SizedBox(height: 10),
            _formula(
              '2. Standar NEMA',
              'Hasil = MaxDeviasi / Rerata',
              'Hitung rata-rata, cari deviasi tiap fasa, lalu bagi deviasi terbesar dengan nilai rata-rata.',
            ),
          ],
        ),
      ),
      _section(
        icon: Icons.lightbulb_outline_rounded,
        color: const Color(0xFF10B981),
        title: 'Cara Mengatasi Ketidakseimbangan',
        child: Text(
          '• Pemerataan Beban: sebar beban satu fasa secara proporsional antara R, S, dan T.\n\n'
          '• Peralatan 3-Phase: untuk beban besar, gunakan perangkat tiga fasa simetris bila memungkinkan.\n\n'
          '• Pemeriksaan Sambungan: cek terminal, MCB/NFB, sambungan longgar, dan korosi yang dapat menyebabkan drop pada salah satu fasa.',
          style: TextStyle(fontSize: 12, height: 1.5, color: bodyColor),
        ),
      ),
    ];

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns = constraints.maxWidth >= 760;
            final width = twoColumns
                ? (constraints.maxWidth - 14) / 2
                : constraints.maxWidth;

            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final section in sections)
                  SizedBox(width: width, child: section),
              ],
            );
          },
        ),
        const SizedBox(height: 22),
        Text(
          'Kalkulator Arus 3-Phase • Versi Offline-Pro 1.7.0',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10,
            color: isLight ? Colors.black38 : Colors.white38,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Copyright © 2026 by • MJR',
          style: TextStyle(
            fontSize: 11,
            color: Color(0xFFF59E0B),
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _section({
    required IconData icon,
    required Color color,
    required String title,
    required Widget child,
  }) {
    return GlassCard(
      isLight: isLight,
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 19, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _threshold(String title, String text, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              height: 1.45,
              color: isLight
                  ? const Color(0xFF475569)
                  : const Color(0xFFCBD5E1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formula(String title, String formula, String description) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isLight
            ? const Color(0xFFF8FAFC)
            : Colors.black.withValues(alpha: .25),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: isLight
                  ? const Color(0xFF075985)
                  : const Color(0xFF7DD3FC),
            ),
          ),
          const SizedBox(height: 7),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isLight
                  ? const Color(0xFFE2E8F0)
                  : const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              formula,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            description,
            style: TextStyle(
              fontSize: 10,
              height: 1.45,
              color: isLight
                  ? const Color(0xFF64748B)
                  : const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }
}
