import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/calculation.dart';
import '../widgets/glass_card.dart';

class HistoryView extends StatelessWidget {
  const HistoryView({
    super.key,
    required this.history,
    required this.isLight,
    required this.onLoad,
    required this.onDelete,
    required this.onClear,
    required this.onToast,
  });

  final List<HistoryEntry> history;
  final bool isLight;
  final ValueChanged<HistoryEntry> onLoad;
  final ValueChanged<String> onDelete;
  final VoidCallback onClear;
  final ValueChanged<String> onToast;

  String _format(DateTime value) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final day = value.day.toString().padLeft(2, '0');
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$day ${months[value.month - 1]} • $hour:$minute';
  }

  String _copyText(HistoryEntry entry) {
    final r = entry.result;
    final formula = r.formulaType == FormulaType.custom
        ? 'Selisih / Total = (Max - Min) / (A + B + C)'
        : 'NEMA (Deviasi Maksimum dari Rata-rata) / Rata-rata';
    final percent = (r.hasil * 100).toStringAsFixed(1);
    final status = r.hasil > .10
        ? 'KRITIS (>10%)'
        : r.hasil > .05
            ? 'PERINGATAN (>5%)'
            : 'AMAN (OK)';

    return '[⚡ LOG UNBALANCE - ${entry.label}]\n'
        'Tanggal: ${entry.timestamp}\n'
        'Formula: $formula\n'
        '----------------------------------------\n'
        'Arus Fasa R: ${r.arusA} A\n'
        'Arus Fasa S: ${r.arusB} A\n'
        'Arus Fasa T: ${r.arusC} A\n'
        '----------------------------------------\n'
        'Nilai Maks: ${r.max} A\n'
        'Nilai Min: ${r.min} A\n'
        'Rata-rata: ${r.average.toStringAsFixed(2)} A\n'
        'Selisih: ${r.selisih} A\n'
        '----------------------------------------\n'
        'Kekurangan Seimbang: $percent% (${r.hasil.toStringAsFixed(3)})\n'
        'Status: $status\n'
        'Dibuat offline via Kalkulator Arus 3-Phase.';
  }

  Future<void> _copy(HistoryEntry entry) async {
    await Clipboard.setData(ClipboardData(text: _copyText(entry)));
    await HapticFeedback.selectionClick();
    onToast('Hasil disalin ke clipboard.');
  }

  Future<void> _confirmDelete(BuildContext context, HistoryEntry entry) async {
    final yes = await showAdaptiveDialog<bool>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: const Text('Hapus catatan?'),
        content: Text('Riwayat “${entry.label}” akan dihapus dari perangkat ini.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: Color(0xFFEF4444)),
            ),
          ),
        ],
      ),
    );
    if (yes != true) return;
    await HapticFeedback.mediumImpact();
    onDelete(entry.id);
  }

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) {
      return GlassCard(
        isLight: isLight,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(
            children: [
              Icon(
                Icons.history_rounded,
                size: 44,
                color: isLight ? Colors.black26 : Colors.white24,
              ),
              const SizedBox(height: 12),
              Text(
                'Belum ada riwayat pengukuran.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isLight
                      ? const Color(0xFF64748B)
                      : const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Simpan hasil dari halaman Hitung untuk melihatnya di sini.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: isLight ? Colors.black38 : Colors.white38,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${history.length} pengukuran tersimpan offline',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isLight
                    ? const Color(0xFF64748B)
                    : const Color(0xFF94A3B8),
              ),
            ),
            TextButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.delete_sweep_outlined, size: 17),
              label: const Text(
                'Hapus Semua',
                style: TextStyle(fontSize: 11),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns = constraints.maxWidth >= 760;
            final cardWidth = twoColumns
                ? (constraints.maxWidth - 12) / 2
                : constraints.maxWidth;

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final entry in history)
                  SizedBox(
                    width: cardWidth,
                    child: _historyCard(context, entry),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _historyCard(BuildContext context, HistoryEntry entry) {
    return GlassCard(
      isLight: isLight,
      radius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: isLight
                            ? const Color(0xFF0F172A)
                            : Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _format(entry.timestamp),
                      style: TextStyle(
                        fontSize: 9,
                        color: isLight ? Colors.black38 : Colors.white38,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusBadge(value: entry.result.hasil),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _phase('Fasa R', entry.result.arusA),
              _phase('Fasa S', entry.result.arusB),
              _phase('Fasa T', entry.result.arusC),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      'Unbalance',
                      style: TextStyle(
                        fontSize: 8,
                        color: isLight ? Colors.black38 : Colors.white38,
                      ),
                    ),
                    Text(
                      '${(entry.result.hasil * 100).toStringAsFixed(1)}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFF59E0B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Rumus: ${entry.result.formulaType == FormulaType.custom ? 'Sederhana (Max-Min)' : 'NEMA'}',
            style: TextStyle(
              fontSize: 9,
              color: isLight ? Colors.black45 : Colors.white38,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _smallButton(
                Icons.refresh_rounded,
                'Buka',
                () => onLoad(entry),
              ),
              _smallButton(
                Icons.copy_rounded,
                'Salin',
                () => _copy(entry),
              ),
              Tooltip(
                message: 'Hapus catatan',
                child: IconButton(
                  onPressed: () => _confirmDelete(context, entry),
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: Color(0xFFEF4444),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _phase(String label, double value) {
    final decimals = value.truncateToDouble() == value ? 0 : 1;
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 8,
              color: isLight ? Colors.black38 : Colors.white38,
            ),
          ),
          Text(
            '${value.toStringAsFixed(decimals)} A',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: isLight
                  ? const Color(0xFF334155)
                  : const Color(0xFFCBD5E1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _smallButton(IconData icon, String label, VoidCallback onPressed) {
    return FilledButton.tonalIcon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        minimumSize: const Size(0, 40),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      icon: Icon(icon, size: 14),
      label: Text(
        label,
        style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final (label, color) = value > .1
        ? ('KRITIS', const Color(0xFFEF4444))
        : value > .05
            ? ('WASPADA', const Color(0xFFF59E0B))
            : ('AMAN', const Color(0xFF10B981));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 8,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    );
  }
}
