// conversion_screen.dart – Main UI screen for TempConv.
//
// UI features:
//   • Dark glassmorphism card for the conversion form.
//   • Animated gradient background.
//   • Dropdown to choose from 6 conversion types.
//   • Input validation (numbers only, no empty field).
//   • Loading spinner while the gRPC call is in-flight.
//   • Result card with the formula that was applied.
//   • Error state with retry button.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/grpc_service.dart';
import '../generated/tempconv.pbgrpc.dart';

// ── Conversion option model ──────────────────────────────────────────
class _ConvOption {
  final String label;
  final String fromUnit;
  final String toUnit;
  final Future<ConversionResponse> Function(GrpcService, double) call;

  const _ConvOption({
    required this.label,
    required this.fromUnit,
    required this.toUnit,
    required this.call,
  });
}

// ── Opacity helper that works across Flutter versions ────────────────
extension _ColorOp on Color {
  Color op(double opacity) => withAlpha((opacity * 255).round());
}

// ── Main screen widget ───────────────────────────────────────────────
class ConversionScreen extends StatefulWidget {
  const ConversionScreen({super.key});

  @override
  State<ConversionScreen> createState() => _ConversionScreenState();
}

class _ConversionScreenState extends State<ConversionScreen>
    with SingleTickerProviderStateMixin {
  final _grpc = GrpcService();
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  late AnimationController _bgAnim;

  // ── Conversion options list ──────────────────────────────────────
  static Future<ConversionResponse> _callCtoF(GrpcService g, double t) =>
      g.celsiusToFahrenheit(t);
  static Future<ConversionResponse> _callCtoK(GrpcService g, double t) =>
      g.celsiusToKelvin(t);
  static Future<ConversionResponse> _callFtoC(GrpcService g, double t) =>
      g.fahrenheitToCelsius(t);
  static Future<ConversionResponse> _callFtoK(GrpcService g, double t) =>
      g.fahrenheitToKelvin(t);
  static Future<ConversionResponse> _callKtoC(GrpcService g, double t) =>
      g.kelvinToCelsius(t);
  static Future<ConversionResponse> _callKtoF(GrpcService g, double t) =>
      g.kelvinToFahrenheit(t);

  final _options = const [
    _ConvOption(
      label: 'Celsius → Fahrenheit',
      fromUnit: '°C',
      toUnit: '°F',
      call: _callCtoF,
    ),
    _ConvOption(
      label: 'Celsius → Kelvin',
      fromUnit: '°C',
      toUnit: 'K',
      call: _callCtoK,
    ),
    _ConvOption(
      label: 'Fahrenheit → Celsius',
      fromUnit: '°F',
      toUnit: '°C',
      call: _callFtoC,
    ),
    _ConvOption(
      label: 'Fahrenheit → Kelvin',
      fromUnit: '°F',
      toUnit: 'K',
      call: _callFtoK,
    ),
    _ConvOption(
      label: 'Kelvin → Celsius',
      fromUnit: 'K',
      toUnit: '°C',
      call: _callKtoC,
    ),
    _ConvOption(
      label: 'Kelvin → Fahrenheit',
      fromUnit: 'K',
      toUnit: '°F',
      call: _callKtoF,
    ),
  ];

  int _selectedIdx = 0;
  _ConvOption get _selected => _options[_selectedIdx];

  // State
  bool _loading = false;
  ConversionResponse? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bgAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bgAnim.dispose();
    _controller.dispose();
    super.dispose();
  }

  // ── Business logic ───────────────────────────────────────────────
  Future<void> _convert() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final temp = double.parse(_controller.text.trim());

    setState(() {
      _loading = true;
      _result = null;
      _error = null;
    });

    try {
      final resp = await _selected.call(_grpc, temp);
      setState(() {
        _result = resp;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('GrpcError(', '').replaceAll(')', '');
        _loading = false;
      });
    }
  }

  // ── Build ────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _bgAnim,
        builder: (context, child) {
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(
                    const Color(0xFF0d1117),
                    const Color(0xFF1a0533),
                    _bgAnim.value,
                  )!,
                  Color.lerp(
                    const Color(0xFF161b22),
                    const Color(0xFF0a1628),
                    _bgAnim.value,
                  )!,
                ],
              ),
            ),
            child: child,
          );
        },
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 32),
                  _buildCard(),
                  const SizedBox(height: 24),
                  if (_loading) _buildSpinner(),
                  if (_result != null && !_loading) _buildResult(),
                  if (_error != null && !_loading) _buildError(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Widgets ──────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Color(0xFF7C3AED), Color(0xFF60A5FA)],
          ).createShader(bounds),
          child: Text(
            '🌡️ TempConv',
            style: GoogleFonts.outfit(
              fontSize: 48,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'gRPC-powered temperature converter',
          style: GoogleFonts.inter(
            fontSize: 16,
            color: Colors.white54,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        decoration: BoxDecoration(
          color: Colors.white.op(0.05),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.op(0.1)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF7C3AED).op(0.3),
              blurRadius: 40,
              spreadRadius: -8,
            ),
          ],
        ),
        padding: const EdgeInsets.all(28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildDropdown(),
              const SizedBox(height: 20),
              _buildInputField(),
              const SizedBox(height: 24),
              _buildConvertButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown() {
    return DropdownButtonFormField<int>(
      initialValue: _selectedIdx,
      dropdownColor: const Color(0xFF1e1e2e),
      style: GoogleFonts.inter(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        labelText: 'Conversion Type',
        labelStyle: GoogleFonts.inter(color: Colors.white60),
        filled: true,
        fillColor: Colors.white.op(0.08),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      items: List.generate(
        _options.length,
        (i) => DropdownMenuItem(
          value: i,
          child: Text(_options[i].label),
        ),
      ),
      onChanged: (v) => setState(() {
        _selectedIdx = v!;
        _result = null;
        _error = null;
      }),
    );
  }

  Widget _buildInputField() {
    return TextFormField(
      controller: _controller,
      keyboardType: const TextInputType.numberWithOptions(
        signed: true,
        decimal: true,
      ),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[-0-9.]')),
      ],
      style: GoogleFonts.outfit(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        labelText: 'Temperature (${_selected.fromUnit})',
        labelStyle: GoogleFonts.inter(color: Colors.white60),
        hintText: 'e.g. 100',
        hintStyle: GoogleFonts.inter(color: Colors.white30),
        filled: true,
        fillColor: Colors.white.op(0.08),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF7C3AED), width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        suffixText: _selected.fromUnit,
        suffixStyle: GoogleFonts.inter(
            color: const Color(0xFF60A5FA), fontWeight: FontWeight.bold),
      ),
      validator: (v) {
        if (v == null || v.trim().isEmpty) return 'Please enter a temperature';
        if (double.tryParse(v.trim()) == null) return 'Enter a valid number';
        return null;
      },
      onFieldSubmitted: (_) => _convert(),
    );
  }

  Widget _buildConvertButton() {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: _loading ? null : _convert,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF7C3AED),
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFF7C3AED).op(0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: Text(
          'Convert →',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Widget _buildSpinner() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const CircularProgressIndicator(
            color: Color(0xFF7C3AED),
            strokeWidth: 3,
          ),
          const SizedBox(height: 12),
          Text(
            'Calling gRPC backend…',
            style: GoogleFonts.inter(color: Colors.white54, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildResult() {
    final r = _result!;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      builder: (context, val, child) => Opacity(
        opacity: val,
        child: Transform.translate(
          offset: Offset(0, 20 * (1 - val)),
          child: child,
        ),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF7C3AED).op(0.4)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF7C3AED).op(0.2),
              blurRadius: 30,
              spreadRadius: -5,
            ),
          ],
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              '${r.temperature.toStringAsFixed(4)} ${r.toUnit}',
              style: GoogleFonts.outfit(
                fontSize: 36,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF60A5FA),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              r.formula,
              textAlign: TextAlign.center,
              style: GoogleFonts.sourceCodePro(
                fontSize: 13,
                color: Colors.white54,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _chip(r.fromUnit, const Color(0xFF7C3AED)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(
                    Icons.arrow_forward,
                    color: Colors.white38,
                    size: 16,
                  ),
                ),
                _chip(r.toUnit, const Color(0xFF2563EB)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.op(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.op(0.5)),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      constraints: const BoxConstraints(maxWidth: 480),
      decoration: BoxDecoration(
        color: const Color(0xFFDC2626).op(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDC2626).op(0.4)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFEF4444), size: 28),
          const SizedBox(height: 8),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: const Color(0xFFFCA5A5),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _convert,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Retry'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFEF4444),
            ),
          ),
        ],
      ),
    );
  }
}
