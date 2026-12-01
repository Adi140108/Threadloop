import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/threadloop_models.dart';

/// Fabric chip = pill (radius 999) + 8 px dye fill dot + tint bg + dye text.
/// DESIGN.md §2.2 & §6.
class FabricChip extends StatelessWidget {
  const FabricChip({
    super.key,
    required this.fabric,
    this.selected = false,
    this.onTap,
  });

  final FabricType fabric;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: fabric.tint,
        borderRadius: BorderRadius.circular(ThreadLoopRadii.pill),
        border: Border.all(
          color: selected ? fabric.fill : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: fabric.fill,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            fabric.label,
            style: TextStyle(
              color: fabric.text,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (selected) ...[
            const SizedBox(width: 5),
            Icon(Icons.check, size: 14, color: fabric.text),
          ],
        ],
      ),
    );

    if (onTap == null) return child;
    return GestureDetector(onTap: onTap, child: child);
  }
}

enum StatusTone { ok, progress, attention, problem, idle }

/// Status chip = square-cornered (radius 4) + status colours from DESIGN.md §2.3.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.tone,
  });

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final (Color text, Color bg) = switch (tone) {
      StatusTone.ok => (ThreadLoopColors.okText, ThreadLoopColors.okBg),
      StatusTone.progress => (
          ThreadLoopColors.progressText,
          ThreadLoopColors.progressBg,
        ),
      StatusTone.attention => (
          ThreadLoopColors.attentionText,
          ThreadLoopColors.attentionBg,
        ),
      StatusTone.problem => (
          ThreadLoopColors.problemText,
          ThreadLoopColors.problemBg,
        ),
      StatusTone.idle => (ThreadLoopColors.idleText, ThreadLoopColors.idleBg),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(ThreadLoopRadii.xs),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: text,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// KgStepper for every weight (mono figure, -/+ 0.5 kg, direct typing, quick picks). DESIGN.md §6.
class KgStepper extends StatefulWidget {
  const KgStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1.0,
    this.max = 5000.0,
    this.step = 0.5,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;
  final double step;

  @override
  State<KgStepper> createState() => _KgStepperState();
}

class _KgStepperState extends State<KgStepper> {
  late final TextEditingController _ctrl;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: _formatKg(widget.value));
    _focusNode = FocusNode()..addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(covariant KgStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focusNode.hasFocus && oldWidget.value != widget.value) {
      _ctrl.text = _formatKg(widget.value);
    }
  }

  String _formatKg(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      final parsed = double.tryParse(_ctrl.text.trim());
      if (parsed == null) {
        _ctrl.text = _formatKg(widget.value);
      } else {
        final clamped = parsed.clamp(widget.min, widget.max);
        _ctrl.text = _formatKg(clamped);
        widget.onChanged(clamped);
      }
    }
  }

  void _update(double next) {
    final clamped = next.clamp(widget.min, widget.max);
    final rounded = (clamped * 2).round() / 2;
    _ctrl.text = _formatKg(rounded);
    widget.onChanged(rounded);
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ThreadLoopColors.white,
        borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
        border: Border.all(color: ThreadLoopColors.lineStrong),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _StepButton(
                icon: Icons.remove,
                onTap: () => _update(widget.value - widget.step),
              ),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  focusNode: _focusNode,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: ThreadLoopColors.ink,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    suffixText: ' kg',
                    suffixStyle: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: ThreadLoopColors.muted,
                    ),
                  ),
                  onChanged: (text) {
                    final parsed = double.tryParse(text.trim());
                    if (parsed != null &&
                        parsed >= widget.min &&
                        parsed <= widget.max) {
                      widget.onChanged(parsed);
                    }
                  },
                ),
              ),
              _StepButton(
                icon: Icons.add,
                onTap: () => _update(widget.value + widget.step),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [5.0, 10.0, 25.0, 50.0].map((delta) {
              return ActionChip(
                label: Text('+${delta.toInt()} kg'),
                backgroundColor: ThreadLoopColors.paper,
                side: const BorderSide(color: ThreadLoopColors.line),
                labelStyle: const TextStyle(
                  color: ThreadLoopColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                onPressed: () => _update(widget.value + delta),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ThreadLoopColors.mint50,
      borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, color: ThreadLoopColors.green700),
        ),
      ),
    );
  }
}

/// Receipt-style Weigh slip showing the sum (DESIGN.md §5.1).
class WeighSlipCard extends StatelessWidget {
  const WeighSlipCard({
    super.key,
    required this.idLabel,
    required this.kg,
    required this.rateInr,
    required this.totalInr,
    required this.categoryLabel,
    this.note,
    this.isVerified = false,
  });

  final String idLabel;
  final double kg;
  final int rateInr;
  final int totalInr;
  final String categoryLabel;
  final String? note;
  final bool isVerified;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ThreadLoopColors.white,
        borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
        border: Border.all(color: ThreadLoopColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isVerified ? 'VERIFIED WEIGH SLIP' : 'ESTIMATED WEIGH SLIP',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: ThreadLoopColors.muted,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                idLabel,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  color: ThreadLoopColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '₹$totalInr',
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 34,
              fontWeight: FontWeight.w700,
              color: ThreadLoopColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Category',
                  style: TextStyle(color: ThreadLoopColors.muted, fontSize: 13)),
              Text(categoryLabel,
                  style: const TextStyle(
                      color: ThreadLoopColors.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Calculation',
                  style: TextStyle(color: ThreadLoopColors.muted, fontSize: 13)),
              Text(
                '${kg.toStringAsFixed(1)} kg × ₹$rateInr/kg',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: ThreadLoopColors.ink,
                ),
              ),
            ],
          ),
          if (note != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: ThreadLoopColors.mint50,
                borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
              ),
              child: Text(
                note!,
                style: const TextStyle(
                  color: ThreadLoopColors.green700,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Pool bar showing progress towards recycler minimum (DESIGN.md §5.2).
class PoolBar extends StatelessWidget {
  const PoolBar({
    super.key,
    required this.totalKg,
    required this.thresholdKg,
    required this.color,
  });

  final double totalKg;
  final double thresholdKg;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = (totalKg / thresholdKg).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(ThreadLoopRadii.pill),
          child: Container(
            height: 12,
            width: double.infinity,
            decoration: BoxDecoration(
              color: ThreadLoopColors.paper,
              border: Border.all(color: ThreadLoopColors.line),
              borderRadius: BorderRadius.circular(ThreadLoopRadii.pill),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: ratio,
              child: Container(color: color),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${totalKg.toStringAsFixed(1)} kg pooled',
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: ThreadLoopColors.ink,
              ),
            ),
            Text(
              '${thresholdKg.toStringAsFixed(0)} kg · recycler min',
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: ThreadLoopColors.muted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Crisp 4-colour Google "G" mark.
class GoogleLogoIcon extends StatelessWidget {
  const GoogleLogoIcon({super.key, this.size = 20});
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.21;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red (top-left to top-right)
    canvas.drawArc(rect, -math.pi * 0.85, math.pi * 0.62, false,
        arcPaint(const Color(0xFFEA4335)));
    // Yellow (left)
    canvas.drawArc(rect, math.pi * 0.62, math.pi * 0.53, false,
        arcPaint(const Color(0xFFFBBC05)));
    // Green (bottom)
    canvas.drawArc(rect, math.pi * 0.14, math.pi * 0.48, false,
        arcPaint(const Color(0xFF34A853)));
    // Blue (right arc + horizontal bar)
    canvas.drawArc(rect, -math.pi * 0.04, math.pi * 0.22, false,
        arcPaint(const Color(0xFF4285F4)));

    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.50,
        size.height * 0.41,
        size.width * 0.46,
        stroke * 0.92,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
