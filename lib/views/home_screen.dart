import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/calculation.dart';
import '../services/calculator_service.dart';
import '../services/storage_service.dart';
import '../widgets/glass_card.dart';
import '../widgets/phase_vector_graph.dart';
import 'guide_view.dart';
import 'history_view.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _amber = Color(0xFFF59E0B);
  static const List<Preset> _presets = [
    Preset(
      name: 'Sistem Seimbang',
      arusA: 100,
      arusB: 100,
      arusC: 100,
      description: 'Kondisi ideal beban terbagi merata sempurna.',
    ),
    Preset(
      name: 'Batas Peringatan (PLC)',
      arusA: 205,
      arusB: 195,
      arusC: 180,
      description: 'Mulai tidak seimbang ringan. Periksa pembagian beban.',
    ),
    Preset(
      name: 'Kritis (Kerusakan Motor)',
      arusA: 120,
      arusB: 70,
      arusC: 155,
      description: 'Contoh unbalance tinggi yang memerlukan evaluasi segera.',
    ),
  ];

  final _arusA = TextEditingController(text: '288');
  final _arusB = TextEditingController(text: '285');
  final _arusC = TextEditingController(text: '278');
  final _panel = TextEditingController(text: 'Incoming Panel LV 211');

  FormulaType _formula = FormulaType.custom;
  CalculationResult? _result;
  List<HistoryEntry> _history = <HistoryEntry>[];
  bool _isLight = false;
  bool _loaded = false;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    for (final controller in [_arusA, _arusB, _arusC]) {
      controller.addListener(_recalculate);
    }
    _loadState();
    _result = _calculate();
  }

  Future<void> _loadState() async {
    final theme = await StorageService.loadLightTheme();
    final history = await StorageService.loadHistory();
    if (!mounted) return;
    setState(() {
      _isLight = theme;
      _history = history;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    for (final controller in [_arusA, _arusB, _arusC]) {
      controller.removeListener(_recalculate);
      controller.dispose();
    }
    _panel.dispose();
    super.dispose();
  }

  double _parse(TextEditingController controller) {
    return double.tryParse(controller.text.trim().replaceAll(',', '.')) ?? 0;
  }

  CalculationResult? _calculate() {
    return CalculatorService.calculate(
      arusA: _parse(_arusA),
      arusB: _parse(_arusB),
      arusC: _parse(_arusC),
      formulaType: _formula,
    );
  }

  void _recalculate() {
    if (!mounted) return;
    setState(() => _result = _calculate());
  }

  void _selectFormula(FormulaType formula) {
    HapticFeedback.selectionClick();
    setState(() {
      _formula = formula;
      _result = _calculate();
    });
  }

  void _applyPreset(Preset preset) {
    HapticFeedback.selectionClick();
    setState(() {
      _arusA.text = _formatInput(preset.arusA);
      _arusB.text = _formatInput(preset.arusB);
      _arusC.text = _formatInput(preset.arusC);
      _panel.text = preset.name;
      _result = _calculate();
    });
    _toast('Mencoba skenario: ${preset.name}');
  }

  String _formatInput(double value) => value == value.truncateToDouble() ? value.toInt().toString() : value.toString();

  Future<void> _saveResult() async {
    HapticFeedback.mediumImpact();
    final result = _calculate();
    if (result == null) {
      _toast('Masukkan angka arus fasa > 0 terlebih dahulu.');
      return;
    }

    final now = DateTime.now();
    final label = _panel.text.trim().isEmpty
        ? 'Measurement fasa ${_formatInput(result.arusA)}/${_formatInput(result.arusB)}/${_formatInput(result.arusC)}'
        : _panel.text.trim();
    final entry = HistoryEntry(
      id: 'entry_${now.microsecondsSinceEpoch}',
      label: label,
      result: result,
      timestamp: now,
    );
    final next = <HistoryEntry>[entry, ..._history];
    await StorageService.saveHistory(next);
    if (!mounted) return;
    setState(() => _history = next);
    _toast('Berhasil disimpan ke riwayat offline.');
  }

  Future<void> _deleteHistory(String id) async {
    final next = _history.where((entry) => entry.id != id).toList();
    await StorageService.saveHistory(next);
    if (!mounted) return;
    setState(() => _history = next);
    _toast('Catatan riwayat dihapus.');
  }

  Future<void> _clearHistory() async {
    final yes = await showAdaptiveDialog<bool>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: const Text('Hapus semua riwayat?'),
        content: const Text('Semua pengukuran lokal akan dihapus dan tindakan ini tidak dapat dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (yes != true) return;
    await StorageService.saveHistory(const <HistoryEntry>[]);
    if (!mounted) return;
    setState(() => _history = <HistoryEntry>[]);
    _toast('Semua riwayat lokal dihapus.');
  }

  void _loadEntry(HistoryEntry entry) {
    HapticFeedback.selectionClick();
    setState(() {
      _arusA.text = _formatInput(entry.result.arusA);
      _arusB.text = _formatInput(entry.result.arusB);
      _arusC.text = _formatInput(entry.result.arusC);
      _panel.text = entry.label;
      _formula = entry.result.formulaType;
      _result = _calculate();
      _tabIndex = 0;
    });
    _toast('Riwayat "${entry.label}" dimuat.');
  }

  Future<void> _toggleTheme() async {
    HapticFeedback.selectionClick();
    final next = !_isLight;
    setState(() => _isLight = next);
    await StorageService.saveLightTheme(next);
  }

  void _clearInputs() {
    HapticFeedback.selectionClick();
    setState(() {
      _arusA.clear();
      _arusB.clear();
      _arusC.clear();
      _panel.clear();
      _result = null;
    });
    _toast('Input dikosongkan.');
  }

  Future<void> _resetAllData() async {
    final yes = await showAdaptiveDialog<bool>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: const Text('Reset data aplikasi?'),
        content: const Text('Tema, input, dan seluruh riwayat offline akan dikembalikan ke kondisi awal.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reset')),
        ],
      ),
    );
    if (yes != true) return;
    await StorageService.clearAppData();
    if (!mounted) return;
    setState(() {
      _isLight = false;
      _history = <HistoryEntry>[];
      _formula = FormulaType.custom;
      _arusA.text = '288';
      _arusB.text = '285';
      _arusC.text = '278';
      _panel.text = 'Incoming Panel LV 211';
      _result = _calculate();
    });
    _toast('Seluruh data lokal dikembalikan ke awal.');
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 2200),
          margin: const EdgeInsets.fromLTRB(18, 0, 18, 88),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final background = _isLight ? const Color(0xFFF1F5F9) : const Color(0xFF030712);
    final shell = _isLight ? const Color(0xFFF8FAFC) : const Color(0xFF020617);
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;

    final activeTheme = (_isLight
            ? Theme.of(context)
            : ThemeData.dark(useMaterial3: true).copyWith(
                colorScheme: ColorScheme.fromSeed(
                  seedColor: _amber,
                  brightness: Brightness.dark,
                ),
              ))
        .copyWith(
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );

    return Theme(
      data: activeTheme,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          backgroundColor: background,
          body: Stack(
            children: [
              _AmbientBackground(isLight: _isLight),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final medium = constraints.maxWidth >= 600;
                    final expanded = constraints.maxWidth >= 900;
                    final shellWidth = expanded
                        ? math.min(1180.0, constraints.maxWidth - 40).toDouble()
                        : medium
                            ? math.min(820.0, constraints.maxWidth - 28).toDouble()
                            : constraints.maxWidth;
                    final shellHeight = medium
                        ? math.min(980.0, constraints.maxHeight - 20).toDouble()
                        : constraints.maxHeight;

                    final content = Column(
                      children: [
                        _buildHeader(expanded: expanded),
                        Expanded(
                          child: !_loaded
                              ? const Center(
                                  child: CircularProgressIndicator(color: _amber),
                                )
                              : SingleChildScrollView(
                                  keyboardDismissBehavior:
                                      ScrollViewKeyboardDismissBehavior.onDrag,
                                  padding: EdgeInsets.fromLTRB(
                                    expanded ? 24 : 16,
                                    expanded ? 22 : 16,
                                    expanded ? 24 : 16,
                                    expanded ? 28 : (keyboardVisible ? 24 : 92),
                                  ),
                                  physics: Theme.of(context).platform == TargetPlatform.iOS
                                      ? const BouncingScrollPhysics(
                                          parent: AlwaysScrollableScrollPhysics(),
                                        )
                                      : const ClampingScrollPhysics(),
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 220),
                                    switchInCurve: Curves.easeOutCubic,
                                    switchOutCurve: Curves.easeInCubic,
                                    transitionBuilder: (child, animation) {
                                      final offset = Tween<Offset>(
                                        begin: const Offset(.035, 0),
                                        end: Offset.zero,
                                      ).animate(animation);
                                      return FadeTransition(
                                        opacity: animation,
                                        child: SlideTransition(
                                          position: offset,
                                          child: child,
                                        ),
                                      );
                                    },
                                    child: KeyedSubtree(
                                      key: ValueKey(_tabIndex),
                                      child: _buildTab(expanded: expanded),
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    );

                    return Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        width: shellWidth,
                        height: shellHeight,
                        decoration: BoxDecoration(
                          color: shell.withValues(alpha: _isLight ? .97 : .88),
                          borderRadius: BorderRadius.circular(medium ? 30 : 0),
                          border: medium
                              ? Border.all(
                                  color: _isLight
                                      ? const Color(0xFFCBD5E1)
                                      : const Color(0xFF1E293B),
                                )
                              : null,
                          boxShadow: medium
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: _isLight ? .08 : .42,
                                    ),
                                    blurRadius: 38,
                                    offset: const Offset(0, 18),
                                  ),
                                ]
                              : null,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: expanded
                            ? Row(
                                children: [
                                  _buildNavigationRail(),
                                  VerticalDivider(
                                    width: 1,
                                    thickness: 1,
                                    color: _isLight
                                        ? const Color(0xFFE2E8F0)
                                        : Colors.white.withValues(alpha: .07),
                                  ),
                                  Expanded(child: content),
                                ],
                              )
                            : content,
                      ),
                    );
                  },
                ),
              ),
              if (!keyboardVisible)
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth >= 900) {
                        return const SizedBox.shrink();
                      }
                      return Align(
                        alignment: Alignment.bottomCenter,
                        child: _buildBottomDock(),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader({required bool expanded}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
      decoration: BoxDecoration(
        color: (_isLight ? Colors.white : Colors.white).withValues(alpha: _isLight ? .78 : .025),
        border: Border(bottom: BorderSide(color: _isLight ? const Color(0xFFE2E8F0) : Colors.white.withValues(alpha: .08))),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFBBF24), Color(0xFFF97316)],
              ),
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: _amber.withValues(alpha: .38),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(Icons.bolt_rounded, size: 27, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expanded ? 'Kalkulator Arus 3 Phase' : 'Arus 3 Phase',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: expanded ? 21 : 19,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.4,
                    color: _isLight ? const Color(0xFF0F172A) : Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const DecoratedBox(
                      decoration: BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle),
                      child: SizedBox.square(dimension: 7),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Unbalance R · S · T · offline · by MJR',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _isLight ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _headerButton(
            tooltip: _isLight ? 'Gunakan mode gelap' : 'Gunakan mode terang',
            icon: _isLight ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
            color: _isLight ? const Color(0xFF92400E) : const Color(0xFFFACC15),
            onTap: _toggleTheme,
          ),
          const SizedBox(width: 6),
          _headerButton(
            tooltip: 'Tentang aplikasi',
            icon: Icons.info_outline_rounded,
            color: _amber,
            onTap: _showAbout,
          ),
        ],
      ),
    );
  }

  Widget _headerButton({
    required String tooltip,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _isLight
                ? const Color(0xFFF1F5F9)
                : Colors.white.withValues(alpha: .05),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: _isLight
                  ? const Color(0xFFE2E8F0)
                  : Colors.white.withValues(alpha: .08),
            ),
          ),
          child: Icon(icon, size: 20, color: color),
        ),
      ),
    );
  }

  Widget _buildTab({required bool expanded}) {
    return switch (_tabIndex) {
      0 => _calculatorView(expanded: expanded),
      1 => _vectorView(expanded: expanded),
      2 => HistoryView(
          history: _history,
          isLight: _isLight,
          onLoad: _loadEntry,
          onDelete: _deleteHistory,
          onClear: _clearHistory,
          onToast: _toast,
        ),
      _ => GuideView(isLight: _isLight),
    };
  }

  Widget _calculatorView({required bool expanded}) {
    final resultWidget = _result != null ? _resultCard(_result!) : _emptyResult();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (expanded)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _inputCard()),
              const SizedBox(width: 18),
              Expanded(child: resultWidget),
            ],
          )
        else ...[
          _inputCard(),
          const SizedBox(height: 16),
          resultWidget,
        ],
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                'COBA SKENARIO LAPANGAN',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w900,
                  color: _isLight ? const Color(0xFF64748B) : Colors.white54,
                ),
              ),
            ),
            Text(
              'ketuk untuk isi otomatis',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: _isLight ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        _presetStrip(expanded: expanded),
      ],
    );
  }

  Widget _presetStrip({required bool expanded}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useRow = expanded || constraints.maxWidth >= 620;

        if (useRow) {
          return Row(
            children: _presets.indexed.map((item) {
              final (index, preset) = item;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: index < _presets.length - 1 ? 8 : 0,
                  ),
                  child: _presetCard(preset),
                ),
              );
            }).toList(),
          );
        }

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: Theme.of(context).platform == TargetPlatform.iOS
              ? const BouncingScrollPhysics()
              : const ClampingScrollPhysics(),
          child: Row(
            children: _presets.indexed.map((item) {
              final (index, preset) = item;
              return Padding(
                padding: EdgeInsets.only(
                  right: index < _presets.length - 1 ? 8 : 0,
                ),
                child: SizedBox(width: 188, child: _presetCard(preset)),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _presetCard(Preset preset) {
    final values = [preset.arusA, preset.arusB, preset.arusC];
    final ratio = (values.reduce(math.max) - values.reduce(math.min)) /
        values.reduce((a, b) => a + b);
    final statusColor = ratio > .10
        ? const Color(0xFFEF4444)
        : ratio > .05
            ? _amber
            : const Color(0xFF10B981);
    return Semantics(
      button: true,
      label: 'Gunakan preset ${preset.name}',
      child: InkWell(
        onTap: () => _applyPreset(preset),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 104,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _isLight ? Colors.white : Colors.white.withValues(alpha: .035),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _isLight
                  ? const Color(0xFFE2E8F0)
                  : Colors.white.withValues(alpha: .07),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                    child: const SizedBox.square(dimension: 8),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      preset.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: _isLight ? const Color(0xFF1E293B) : Colors.white,
                      ),
                    ),
                  ),
                  Text(
                    '${(ratio * 100).toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                'R ${_formatInput(preset.arusA)}A · S ${_formatInput(preset.arusB)}A · T ${_formatInput(preset.arusC)}A',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: _isLight
                      ? const Color(0xFF475569)
                      : const Color(0xFFCBD5E1),
                ),
              ),
              const SizedBox(height: 5),
              Expanded(
                child: Text(
                  preset.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.35,
                    color: _isLight
                        ? const Color(0xFF64748B)
                        : const Color(0xFF94A3B8),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inputCard() {
    return GlassCard(
      isLight: _isLight,
      radius: 28,
      padding: const EdgeInsets.all(18),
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
                      'Input Arus Fasa',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: _isLight ? const Color(0xFF1E293B) : Colors.white,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Masukkan hasil clamp meter tiap fasa (ampere).',
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        color: _isLight ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: 'Kosongkan input',
                child: InkWell(
                  onTap: _clearInputs,
                  borderRadius: BorderRadius.circular(13),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _isLight ? const Color(0xFFF1F5F9) : Colors.white.withValues(alpha: .05),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: _isLight ? const Color(0xFFE2E8F0) : Colors.white.withValues(alpha: .08),
                      ),
                    ),
                    child: Icon(
                      Icons.refresh_rounded,
                      size: 19,
                      color: _isLight ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'NAMA PANEL / TRAFO',
            style: TextStyle(
              fontSize: 10.5,
              letterSpacing: 1,
              fontWeight: FontWeight.w900,
              color: _isLight ? const Color(0xFF64748B) : Colors.white54,
            ),
          ),
          const SizedBox(height: 7),
          _field(
            controller: _panel,
            hint: 'Contoh: Incoming Panel LV 211',
            numeric: false,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _phaseField(
                  'FASA R',
                  _arusA,
                  const Color(0xFFEF4444),
                  textInputAction: TextInputAction.next,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _phaseField(
                  'FASA S',
                  _arusB,
                  const Color(0xFFF59E0B),
                  textInputAction: TextInputAction.next,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _phaseField(
                  'FASA T',
                  _arusC,
                  _isLight ? const Color(0xFF57534E) : const Color(0xFFA8A29E),
                  textInputAction: TextInputAction.done,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Divider(height: 1, color: _isLight ? const Color(0xFFE2E8F0) : Colors.white.withValues(alpha: .07)),
          const SizedBox(height: 15),
          Text(
            'RUMUS UNBALANCE',
            style: TextStyle(
              fontSize: 10.5,
              letterSpacing: 1,
              fontWeight: FontWeight.w900,
              color: _isLight ? const Color(0xFF64748B) : Colors.white54,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: _isLight ? const Color(0xFFF1F5F9) : Colors.black.withValues(alpha: .30),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: _isLight ? const Color(0xFFE2E8F0) : Colors.white.withValues(alpha: .06),
              ),
            ),
            child: Row(
              children: [
                Expanded(child: _segment('Sederhana', '(Max − Min) / Total', FormulaType.custom)),
                const SizedBox(width: 5),
                Expanded(child: _segment('NEMA', 'Max Deviasi / Rata-rata', FormulaType.nema)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton.icon(
              onPressed: _saveResult,
              style: FilledButton.styleFrom(
                backgroundColor: _amber,
                foregroundColor: const Color(0xFF0F172A),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
              ),
              icon: const Icon(Icons.save_rounded, size: 20),
              label: const Text(
                'SIMPAN KE RIWAYAT',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: .4),
              ),
            ),
          ),
          const SizedBox(height: 9),
          Center(
            child: Text(
              'Hasil di bawah terhitung otomatis saat angka diubah.',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: _isLight ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required bool numeric,
    TextInputAction textInputAction = TextInputAction.next,
    bool bare = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      textInputAction: textInputAction,
      autocorrect: !numeric,
      enableSuggestions: !numeric,
      inputFormatters: numeric
          ? [
              TextInputFormatter.withFunction((oldValue, newValue) {
                final valid = RegExp(r'^\d*([.,]\d*)?$')
                    .hasMatch(newValue.text.trim());
                return valid ? newValue : oldValue;
              }),
            ]
          : null,
      onSubmitted: (_) {
        if (textInputAction == TextInputAction.done) {
          FocusScope.of(context).unfocus();
        } else {
          FocusScope.of(context).nextFocus();
        }
      },
      style: TextStyle(
        fontSize: numeric ? 24 : 13.5,
        height: 1.1,
        fontWeight: numeric ? FontWeight.w900 : FontWeight.w600,
        color: _isLight ? const Color(0xFF0F172A) : Colors.white,
      ),
      textAlign: numeric ? TextAlign.center : TextAlign.start,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontSize: numeric ? 20 : 12,
          color: _isLight ? Colors.black26 : Colors.white24,
        ),
        suffixText: numeric ? 'A' : null,
        suffixStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w900,
          color: _isLight ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
        ),
        filled: !bare,
        fillColor: _isLight
            ? const Color(0xFFF1F5F9)
            : Colors.black.withValues(alpha: .28),
        contentPadding: bare
            ? const EdgeInsets.symmetric(horizontal: 4, vertical: 8)
            : const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: bare
            ? InputBorder.none
            : OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: _isLight
                      ? const Color(0xFFE2E8F0)
                      : Colors.white.withValues(alpha: .06),
                ),
              ),
        focusedBorder: bare
            ? InputBorder.none
            : OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: _amber, width: 1.6),
              ),
      ),
    );
  }

  Widget _phaseField(
    String label,
    TextEditingController controller,
    Color color, {
    required TextInputAction textInputAction,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 11, 8, 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: _isLight ? .07 : .10),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: color.withValues(alpha: .38)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: const SizedBox.square(dimension: 8),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .6,
                  color: color,
                ),
              ),
            ],
          ),
          _field(
            controller: controller,
            hint: '0',
            numeric: true,
            textInputAction: textInputAction,
            bare: true,
          ),
        ],
      ),
    );
  }

  Widget _segment(String label, String sub, FormulaType type) {
    final selected = _formula == type;
    final fg = selected
        ? const Color(0xFF0F172A)
        : (_isLight ? const Color(0xFF475569) : const Color(0xFFCBD5E1));
    return InkWell(
      onTap: () => _selectFormula(type),
      borderRadius: BorderRadius.circular(13),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? _amber : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: fg),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: fg.withValues(alpha: .72),
              ),
            ),
          ],
        ),
      ),
    );
  }

  _Severity _severity(double ratio) {
    if (ratio > .10) {
      return const _Severity('Kondisi Kritis / Berbahaya', 'Ketidakseimbangan > 10%. Segera evaluasi pembagian beban, koneksi, dan batas operasi peralatan tiga fasa.', Color(0xFFEF4444), Icons.cancel_rounded);
    }
    if (ratio > .05) {
      return const _Severity('Peringatan Unbalance Beban', 'Ketidakseimbangan 5% - 10%. Pertimbangkan pemerataan beban dan pemeriksaan instalasi sebelum operasi jangka panjang.', Color(0xFFF59E0B), Icons.warning_amber_rounded);
    }
    return const _Severity('Sistem Stabil & Sangat Seimbang', 'Ketidakseimbangan < 5%. Pembagian arus antar-fasa berada pada rentang yang baik untuk pemantauan lapangan.', Color(0xFF10B981), Icons.check_circle_rounded);
  }

  Widget _resultCard(CalculationResult result) {
    final severity = _severity(result.hasil);
    final neutral = CalculatorService.neutralCurrent(
      result.arusA,
      result.arusB,
      result.arusC,
    );
    return GlassCard(
      isLight: _isLight,
      radius: 28,
      padding: const EdgeInsets.all(18),
      borderColor: severity.color.withValues(alpha: .32),
      backgroundColor: severity.color.withValues(alpha: _isLight ? .05 : .07),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: severity.color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: severity.color.withValues(alpha: .25)),
                ),
                child: Icon(severity.icon, size: 24, color: severity.color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      severity.title.toUpperCase(),
                      style: TextStyle(
                        fontSize: 12.5,
                        letterSpacing: .4,
                        fontWeight: FontWeight.w900,
                        color: severity.color,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      severity.description,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                        color: _isLight ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${(result.hasil * 100).toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 36,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.8,
                      color: severity.color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'unbalance',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: _isLight ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _thresholdGauge(result.hasil),
          const SizedBox(height: 18),
          _phaseBar('R', result.arusA, const Color(0xFFEF4444), result),
          const SizedBox(height: 9),
          _phaseBar('S', result.arusB, const Color(0xFFF59E0B), result),
          const SizedBox(height: 9),
          _phaseBar(
            'T',
            result.arusC,
            _isLight ? const Color(0xFF57534E) : const Color(0xFFA8A29E),
            result,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: _metricTile('Rata-rata', '${result.average.toStringAsFixed(1)} A')),
              const SizedBox(width: 8),
              Expanded(child: _metricTile('Selisih', '${_formatInput(result.selisih)} A')),
              const SizedBox(width: 8),
              Expanded(
                child: _metricTile(
                  'Netral*',
                  '${neutral.toStringAsFixed(1)} A',
                  color: const Color(0xFF0EA5E9),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: _metricTile('Total', '${_formatInput(result.total)} A')),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _isLight ? Colors.white.withValues(alpha: .72) : Colors.black.withValues(alpha: .24),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: _isLight ? const Color(0xFFE2E8F0) : Colors.white.withValues(alpha: .06),
              ),
            ),
            child: Column(
              children: [
                _resultRow('Arus maksimum', '${_formatInput(result.max)} A'),
                _resultRow('Arus minimum', '${_formatInput(result.min)} A'),
                Divider(color: _isLight ? const Color(0xFFE2E8F0) : Colors.white.withValues(alpha: .07)),
                if (result.formulaType == FormulaType.custom) ...[
                  _resultRow('Rumus', '(Max − Min) / Total', highlight: true),
                  _resultRow(
                    'Substitusi',
                    '(${_formatInput(result.max)} − ${_formatInput(result.min)}) / ${_formatInput(result.total)}',
                    small: true,
                  ),
                ] else ...[
                  _resultRow('Rumus NEMA', 'Max Deviasi / Rata-rata', highlight: true),
                  _resultRow('Deviasi terbesar', '${result.maxDev.toStringAsFixed(1)} A', blue: true),
                  _resultRow(
                    'Substitusi',
                    '${result.maxDev.toStringAsFixed(1)} / ${result.average.toStringAsFixed(1)}',
                    small: true,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 9),
          Text(
            '*Estimasi arus netral teoretis akibat unbalance fasa.',
            style: TextStyle(
              fontSize: 10,
              fontStyle: FontStyle.italic,
              color: _isLight ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _thresholdGauge(double ratio) {
    // Skala 0–15%: hijau <5, kuning 5–10, merah >10.
    final fraction = (ratio / .15).clamp(0.0, 1.0).toDouble();
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final markerLeft = (constraints.maxWidth * fraction - 7)
                .clamp(0.0, math.max(0.0, constraints.maxWidth - 14))
                .toDouble();
            return SizedBox(
              height: 22,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 6,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: Container(height: 10, color: const Color(0xFF10B981).withValues(alpha: .75)),
                          ),
                          Expanded(
                            flex: 5,
                            child: Container(height: 10, color: const Color(0xFFF59E0B).withValues(alpha: .8)),
                          ),
                          Expanded(
                            flex: 5,
                            child: Container(height: 10, color: const Color(0xFFEF4444).withValues(alpha: .8)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: markerLeft,
                    top: 1,
                    child: Container(
                      width: 14,
                      height: 20,
                      decoration: BoxDecoration(
                        color: _isLight ? const Color(0xFF0F172A) : Colors.white,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: _isLight ? Colors.white : const Color(0xFF0F172A),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: .3),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 5),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _gaugeLabel('0%'),
            _gaugeLabel('5% waspada'),
            _gaugeLabel('10% kritis'),
            _gaugeLabel('15%+'),
          ],
        ),
      ],
    );
  }

  Widget _gaugeLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 9.5,
        fontWeight: FontWeight.w800,
        color: _isLight ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
      ),
    );
  }

  Widget _phaseBar(String label, double value, Color color, CalculationResult result) {
    final fraction = result.max <= 0 ? 0.0 : (value / result.max).clamp(0.0, 1.0).toDouble();
    final deviation = result.average <= 0
        ? 0.0
        : (value - result.average) / result.average * 100;
    final deviationText =
        '${deviation >= 0 ? '+' : ''}${deviation.toStringAsFixed(1)}%';
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: _isLight ? .12 : .16),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: .35)),
          ),
          child: Text(
            label,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: color),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: Stack(
              children: [
                Container(
                  height: 14,
                  color: _isLight
                      ? const Color(0xFFE2E8F0)
                      : Colors.white.withValues(alpha: .08),
                ),
                FractionallySizedBox(
                  widthFactor: fraction,
                  child: Container(height: 14, color: color),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 66,
          child: Text(
            '${_formatInput(value)} A',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: _isLight ? const Color(0xFF1E293B) : Colors.white,
            ),
          ),
        ),
        SizedBox(
          width: 54,
          child: Text(
            deviationText,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: deviation.abs() > 10
                  ? const Color(0xFFEF4444)
                  : deviation.abs() > 5
                      ? _amber
                      : const Color(0xFF10B981),
            ),
          ),
        ),
      ],
    );
  }

  Widget _metricTile(String label, String value, {Color? color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
      decoration: BoxDecoration(
        color: _isLight ? Colors.white.withValues(alpha: .72) : Colors.black.withValues(alpha: .24),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: _isLight ? const Color(0xFFE2E8F0) : Colors.white.withValues(alpha: .06),
        ),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: _isLight ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: color ?? (_isLight ? const Color(0xFF1E293B) : Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultRow(String label, String value, {bool highlight = false, bool small = false, bool blue = false}) {
    final valueColor = blue ? const Color(0xFF0EA5E9) : highlight ? _amber : (_isLight ? const Color(0xFF1E293B) : Colors.white);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(label, style: TextStyle(fontSize: small ? 10.5 : 12, color: _isLight ? const Color(0xFF64748B) : const Color(0xFF94A3B8), fontWeight: FontWeight.w600))),
        const SizedBox(width: 10),
        Flexible(child: Text(value, textAlign: TextAlign.right, style: TextStyle(fontSize: small ? 10.5 : 12, fontWeight: FontWeight.w900, color: valueColor))),
      ]),
    );
  }

  Widget _emptyResult() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      decoration: BoxDecoration(
        color: _isLight ? Colors.white : Colors.white.withValues(alpha: .02),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: _isLight ? const Color(0xFFCBD5E1) : Colors.white.withValues(alpha: .09),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.electric_bolt_rounded,
            size: 38,
            color: _isLight ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
          ),
          const SizedBox(height: 12),
          Text(
            'Isi arus R, S, dan T (lebih dari 0) untuk melihat status unbalance.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              fontWeight: FontWeight.w600,
              color: _isLight ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _vectorView({required bool expanded}) {
    final a = _parse(_arusA);
    final b = _parse(_arusB);
    final c = _parse(_arusC);
    final explanation = GlassCard(
      isLight: _isLight,
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Representasi Vektor Geometris',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: _isLight ? const Color(0xFF1E293B) : Colors.white,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Beban fasa 120° diproyeksikan ke diagram visual. Garis putus-putus biru (Netral) menggambarkan estimasi resultan arus akibat ketidakseimbangan tiga fasa.',
            style: TextStyle(
              fontSize: 11,
              height: 1.5,
              color: _isLight
                  ? const Color(0xFF475569)
                  : const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 12),
          _resultRow('Fasa R', '${a.toStringAsFixed(1)} A'),
          _resultRow('Fasa S', '${b.toStringAsFixed(1)} A'),
          _resultRow('Fasa T', '${c.toStringAsFixed(1)} A'),
          _resultRow(
            'Estimasi Arus Netral',
            '${CalculatorService.neutralCurrent(a, b, c).toStringAsFixed(1)} A',
            blue: true,
          ),
        ],
      ),
    );

    if (expanded) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: PhaseVectorGraph(
              arusA: a,
              arusB: b,
              arusC: c,
              isLight: _isLight,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(flex: 2, child: explanation),
        ],
      );
    }

    return Column(
      children: [
        PhaseVectorGraph(
          arusA: a,
          arusB: b,
          arusC: c,
          isLight: _isLight,
        ),
        const SizedBox(height: 14),
        explanation,
      ],
    );
  }

  Widget _buildNavigationRail() {
    return Container(
      width: 104,
      color: (_isLight ? Colors.white : const Color(0xFF0B1120))
          .withValues(alpha: _isLight ? .72 : .72),
      padding: const EdgeInsets.fromLTRB(10, 16, 10, 14),
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _amber.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _amber.withValues(alpha: .24)),
            ),
            child: const Icon(Icons.bolt_rounded, color: _amber, size: 26),
          ),
          const SizedBox(height: 22),
          _railItem(0, Icons.calculate_rounded, 'Hitung'),
          const SizedBox(height: 8),
          _railItem(1, Icons.stacked_line_chart_rounded, 'Grafik'),
          const SizedBox(height: 8),
          _railItem(2, Icons.history_rounded, 'Riwayat', badge: _history.length),
          const SizedBox(height: 8),
          _railItem(3, Icons.menu_book_rounded, 'Panduan'),
          const Spacer(),
          Text(
            'OFFLINE',
            style: TextStyle(
              fontSize: 8,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w900,
              color: _isLight
                  ? const Color(0xFF94A3B8)
                  : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _railItem(
    int index,
    IconData icon,
    String label, {
    int badge = 0,
  }) {
    final selected = _tabIndex == index;
    final foreground = selected
        ? const Color(0xFF0F172A)
        : (_isLight ? const Color(0xFF64748B) : const Color(0xFF94A3B8));

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() => _tabIndex = index);
        },
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? _amber : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            border: selected
                ? Border.all(color: _amber.withValues(alpha: .20))
                : null,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 23, color: foreground),
                    const SizedBox(height: 5),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: foreground,
                      ),
                    ),
                  ],
                ),
              ),
              if (badge > 0)
                Positioned(
                  right: 8,
                  top: -5,
                  child: _navBadge(badge),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomDock() {
    // Jangan gunakan LayoutBuilder di sini. Ketika dock ditempatkan di dalam
    // Align pada Stack, LayoutBuilder dapat menerima tinggi maksimum layar dan
    // membuat child Row ikut meregang vertikal pada iOS. Dock harus selalu
    // memiliki tinggi yang pasti seperti native bottom navigation bar.
    final screenWidth = MediaQuery.sizeOf(context).width;
    final width = math.min(440.0, math.max(0.0, screenWidth - 28)).toDouble();

    return SizedBox(
      width: width,
      height: 74,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: (_isLight ? Colors.white : const Color(0xFF111827))
              .withValues(alpha: _isLight ? .96 : .94),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: _isLight
                ? const Color(0xFFE2E8F0)
                : Colors.white.withValues(alpha: .12),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _isLight ? .08 : .5),
              blurRadius: 28,
              offset: const Offset(0, 13),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _navItem(0, Icons.calculate_rounded, 'Hitung'),
            _navItem(1, Icons.stacked_line_chart_rounded, 'Grafik'),
            _navItem(2, Icons.history_rounded, 'Riwayat', badge: _history.length),
            _navItem(3, Icons.menu_book_rounded, 'Panduan'),
          ],
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label, {int badge = 0}) {
    final selected = _tabIndex == index;
    final foreground = selected
        ? const Color(0xFF0F172A)
        : (_isLight ? const Color(0xFF64748B) : const Color(0xFF94A3B8));

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() => _tabIndex = index);
          },
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: selected
                  ? (_isLight
                      ? const Color(0xFFE2E8F0)
                      : Colors.white.withValues(alpha: .08))
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              border: selected
                  ? Border.all(
                      color: _isLight
                          ? const Color(0xFFCBD5E1)
                          : Colors.white.withValues(alpha: .06),
                    )
                  : null,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 20, color: foreground),
                      const SizedBox(height: 4),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.fade,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          color: foreground,
                        ),
                      ),
                    ],
                  ),
                ),
                if (badge > 0)
                  Positioned(right: 9, top: -3, child: _navBadge(badge)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navBadge(int badge) {
    return Container(
      constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: _amber,
        borderRadius: BorderRadius.circular(20),
      ),
      alignment: Alignment.center,
      child: Text(
        badge > 99 ? '99+' : '$badge',
        style: const TextStyle(
          fontSize: 8,
          height: 1.2,
          fontWeight: FontWeight.w900,
          color: Color(0xFF0F172A),
        ),
      ),
    );
  }

  Future<void> _showAbout() async {
    await showAdaptiveDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: .72),
      builder: (context) => Dialog(
        backgroundColor: _isLight ? Colors.white : const Color(0xFF111827),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30), side: BorderSide(color: _isLight ? const Color(0xFFE2E8F0) : Colors.white.withValues(alpha: .12))),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 52, height: 52, decoration: BoxDecoration(color: _amber.withValues(alpha: .10), shape: BoxShape.circle, border: Border.all(color: _amber.withValues(alpha: .25))), child: const Icon(Icons.bolt_rounded, size: 29, color: _amber)),
              const SizedBox(height: 13),
              Text('3-Phase Current Calculator', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _isLight ? const Color(0xFF0F172A) : Colors.white)),
              const SizedBox(height: 7),
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: _amber.withValues(alpha: .1), borderRadius: BorderRadius.circular(20)), child: const Text('OFFLINE-PRO v1.7.0 • FLUTTER', style: TextStyle(fontSize: 9, letterSpacing: .7, fontWeight: FontWeight.w900, color: _amber))),
              const SizedBox(height: 15),
              Text('Aplikasi utilitas untuk teknisi dan pengguna ketenagalistrikan. Seluruh kalkulasi dan riwayat diproses lokal pada perangkat tanpa membutuhkan domain atau server untuk fungsi utama.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, height: 1.5, color: _isLight ? const Color(0xFF475569) : const Color(0xFFCBD5E1))),
              const SizedBox(height: 14),
              Container(width: double.infinity, padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: _isLight ? const Color(0xFFF8FAFC) : Colors.black.withValues(alpha: .25), borderRadius: BorderRadius.circular(16), border: Border.all(color: _isLight ? const Color(0xFFE2E8F0) : Colors.white.withValues(alpha: .06))), child: const Text('• Kalkulasi Sederhana (Max-Min Ratio)\n• NEMA-style max deviation calculation\n• Grafik vektor fasa 120°\n• Riwayat offline & clipboard native', style: TextStyle(fontSize: 10.5, height: 1.55))),
              const SizedBox(height: 15),
              const Text('Copyright © 2026 by • MJR', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: _amber)),
              const SizedBox(height: 15),
              Row(children: [
                Expanded(child: OutlinedButton.icon(onPressed: () { Navigator.pop(context); _resetAllData(); }, icon: const Icon(Icons.delete_outline_rounded, size: 17), label: const Text('Reset Data', style: TextStyle(fontSize: 10)))),
                const SizedBox(width: 8),
                Expanded(child: FilledButton(onPressed: () => Navigator.pop(context), style: FilledButton.styleFrom(backgroundColor: _amber, foregroundColor: const Color(0xFF0F172A)), child: const Text('Tutup', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)))),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Severity {
  const _Severity(this.title, this.description, this.color, this.icon);
  final String title;
  final String description;
  final Color color;
  final IconData icon;
}

class _AmbientBackground extends StatelessWidget {
  const _AmbientBackground({required this.isLight});
  final bool isLight;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(children: [
        Positioned(top: 90, left: -70, child: _blob(const Color(0xFFF59E0B), 270, isLight ? .14 : .10)),
        Positioned(bottom: 100, right: -80, child: _blob(const Color(0xFF0EA5E9), 300, isLight ? .14 : .08)),
        if (!isLight) Positioned(top: 280, right: 30, child: _blob(const Color(0xFFF59E0B), 180, .07)),
      ]),
    );
  }

  Widget _blob(Color color, double size, double opacity) => Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: color.withValues(alpha: opacity), blurRadius: 100, spreadRadius: 25)]));
}
