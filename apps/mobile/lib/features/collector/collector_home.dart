import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../models/threadloop_models.dart';
import '../../services/threadloop_store.dart';
import '../../widgets/design_components.dart';

class CollectorHomeScreen extends StatelessWidget {
  const CollectorHomeScreen({super.key});

  Future<void> _openDirections(BuildContext context, PickupItem p) async {
    final dest = (p.lat != null && p.lng != null)
        ? '${p.lat},${p.lng}'
        : Uri.encodeComponent(p.address);
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$dest',
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open maps for ${p.address}')),
      );
    }
  }

  Future<void> _scanAndVerify(BuildContext context, PickupItem pickup) async {
    final scanned = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => _QrScannerPage(expectedPickup: pickup),
      ),
    );
    if (scanned == true && context.mounted) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: ThreadLoopColors.paper,
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(ThreadLoopRadii.lg)),
        ),
        builder: (_) => _VerifyPickupSheet(pickup: pickup),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        // Hide rejected and cancelled pickups; sort remaining by distance ascending
        final stops = store.pickups
            .where((p) =>
                p.status != PickupStatus.rejected &&
                p.status != PickupStatus.cancelled)
            .toList()
          ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

        final totalKm = stops.fold<double>(0, (s, p) => s + p.distanceKm);

        return Scaffold(
          backgroundColor: ThreadLoopColors.paper,
          appBar: AppBar(
            backgroundColor: ThreadLoopColors.forest900,
            foregroundColor: ThreadLoopColors.white,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.userName,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
                Text(
                  store.isDemoMode ? 'Collector · Demo Mode' : 'Collector',
                  style: const TextStyle(
                      fontSize: 12, color: ThreadLoopColors.mist),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Switch role',
                icon: const Icon(Icons.logout_outlined),
                onPressed: () async {
                  await store.signOut();
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Map Placeholder at top
              Container(
                height: 176,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: ThreadLoopColors.forest900,
                  borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                  border: Border.all(
                      color: ThreadLoopColors.mint300.withOpacity(0.25)),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _MapGridPlaceholderPainter(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: ThreadLoopColors.forest800,
                                  borderRadius: BorderRadius.circular(
                                      ThreadLoopRadii.pill),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.map_outlined,
                                        size: 14,
                                        color: ThreadLoopColors.mint300),
                                    SizedBox(width: 6),
                                    Text(
                                      'Route Map Placeholder',
                                      style: TextStyle(
                                        color: ThreadLoopColors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${stops.length} stops · ${totalKm.toStringAsFixed(1)} km',
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  color: ThreadLoopColors.mint300,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const Text(
                            'Stops ordered by nearest distance first.',
                            style: TextStyle(
                              color: ThreadLoopColors.mist,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Pickup Stops (nearest first)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: ThreadLoopColors.ink,
                ),
              ),
              const SizedBox(height: 10),
              if (stops.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: ThreadLoopColors.white,
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                    border: Border.all(color: ThreadLoopColors.line),
                  ),
                  child: const Text(
                    'No active stops right now.',
                    style: TextStyle(color: ThreadLoopColors.muted),
                  ),
                )
              else
                ...List.generate(stops.length, (i) {
                  final p = stops[i];
                  final isCollected = p.status == PickupStatus.collected;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: ThreadLoopColors.white,
                      borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                      border: Border.all(color: ThreadLoopColors.lineStrong),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Stop #${i + 1} · ${p.sellerName}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: ThreadLoopColors.ink,
                                ),
                              ),
                            ),
                            StatusChip(
                              label: p.status.label,
                              tone: isCollected
                                  ? StatusTone.ok
                                  : StatusTone.attention,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                p.address,
                                style: const TextStyle(
                                  color: ThreadLoopColors.muted,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: ThreadLoopColors.mint50,
                                borderRadius:
                                    BorderRadius.circular(ThreadLoopRadii.pill),
                              ),
                              child: Text(
                                '${p.distanceKm.toStringAsFixed(1)} km',
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: ThreadLoopColors.green700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            FabricChip(fabric: p.fabric),
                            const SizedBox(width: 8),
                            Text(
                              p.verifiedKg != null
                                  ? '${p.verifiedKg!.toStringAsFixed(1)} kg · ₹${p.finalInr}'
                                  : 'Est. ${p.declaredKg.toStringAsFixed(1)} kg',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        if (!isCollected) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 48,
                                  child: FilledButton.icon(
                                    onPressed: () =>
                                        _scanAndVerify(context, p),
                                    icon: const Icon(Icons.qr_code_scanner,
                                        size: 18),
                                    label: const Text('Scan QR & Verify'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor:
                                          ThreadLoopColors.green700,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                            ThreadLoopRadii.sm),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 48,
                                height: 48,
                                child: OutlinedButton(
                                  onPressed: () =>
                                      _openDirections(context, p),
                                  style: OutlinedButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    foregroundColor:
                                        ThreadLoopColors.green700,
                                    side: const BorderSide(
                                        color: ThreadLoopColors.green700),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                          ThreadLoopRadii.sm),
                                    ),
                                  ),
                                  child: const Icon(
                                      Icons.location_on_outlined,
                                      size: 22),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}

class _MapGridPlaceholderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.06)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final routePaint = Paint()
      ..color = ThreadLoopColors.mint300.withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(28, size.height * 0.72)
      ..quadraticBezierTo(size.width * 0.35, size.height * 0.30,
          size.width * 0.55, size.height * 0.55)
      ..quadraticBezierTo(size.width * 0.76, size.height * 0.78,
          size.width - 32, size.height * 0.38);
    canvas.drawPath(path, routePaint);

    final pinPaint = Paint()..color = ThreadLoopColors.logoVolt;
    canvas.drawCircle(Offset(28, size.height * 0.72), 5, pinPaint);
    canvas.drawCircle(
        Offset(size.width * 0.55, size.height * 0.55), 5, pinPaint);
    canvas.drawCircle(Offset(size.width - 32, size.height * 0.38), 5, pinPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _QrScannerPage extends StatefulWidget {
  const _QrScannerPage({required this.expectedPickup});
  final PickupItem expectedPickup;

  @override
  State<_QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<_QrScannerPage> {
  bool _handled = false;
  String? _mismatchMsg;

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;
      if (raw == widget.expectedPickup.qrToken ||
          raw.contains(widget.expectedPickup.id)) {
        _handled = true;
        Navigator.of(context).pop(true);
        return;
      } else {
        setState(() {
          _mismatchMsg = 'Scanned "$raw" — expected ${widget.expectedPickup.qrToken}';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.expectedPickup;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: ThreadLoopColors.forest900,
        foregroundColor: ThreadLoopColors.white,
        title: Text('Scan QR · ${p.id}'),
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(onDetect: _onDetect),
                Center(
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: ThreadLoopColors.mint300,
                        width: 2.5,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                if (_mismatchMsg != null)
                  Positioned(
                    bottom: 16,
                    left: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ThreadLoopColors.problemBg,
                        borderRadius:
                            BorderRadius.circular(ThreadLoopRadii.sm),
                      ),
                      child: Text(
                        _mismatchMsg!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: ThreadLoopColors.problemText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            color: ThreadLoopColors.forest900,
            padding: const EdgeInsets.all(16),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Point camera at ${p.sellerName}\'s QR (${p.qrToken})',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: ThreadLoopColors.mist,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ThreadLoopColors.white,
                      side: BorderSide(
                          color: ThreadLoopColors.mint300.withOpacity(0.5)),
                    ),
                    child: const Text('Manual / Demo QR Match'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifyPickupSheet extends StatefulWidget {
  const _VerifyPickupSheet({required this.pickup});
  final PickupItem pickup;

  @override
  State<_VerifyPickupSheet> createState() => _VerifyPickupSheetState();
}

class _VerifyPickupSheetState extends State<_VerifyPickupSheet> {
  late double _weighedKg;
  late bool _isSorted;
  late bool _verified;
  late bool _paymentApproved;
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _weighedKg = widget.pickup.verifiedKg ?? widget.pickup.declaredKg;
    _isSorted = widget.pickup.category != WasteCategory.unsorted;
    _verified = widget.pickup.verifiedKg != null;
    _paymentApproved = widget.pickup.paymentApproved;
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _confirmReject(BuildContext context, PickupItem p) {
    showDialog<void>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text('Reject ${p.id}?'),
        content: Text(
          'Are you sure you want to reject pickup ${p.id} from ${p.sellerName}? It will be removed from your stops.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final reason = _noteCtrl.text.trim().isEmpty
                  ? 'Contaminated / mismatch at pickup'
                  : _noteCtrl.text.trim();
              Navigator.of(dCtx).pop();
              ThreadLoopStore.instance.rejectPickup(pickup: p, reason: reason);
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${p.id} rejected')),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: ThreadLoopColors.problemText,
            ),
            child: const Text('Confirm Reject'),
          ),
        ],
      ),
    );
  }

  void _openPaymentApprovalPopup(
    BuildContext context,
    PickupItem p,
    int finalInr,
  ) {
    showDialog<void>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Payment Approval'),
        content: Text(
          'Approve payout of ₹$finalInr to ${p.sellerName} for ${_weighedKg.toStringAsFixed(1)} kg?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ThreadLoopStore.instance.approvePickupPayment(p);
              Navigator.of(dCtx).pop();
              setState(() {
                _paymentApproved = true;
              });
            },
            style: FilledButton.styleFrom(
              backgroundColor: ThreadLoopColors.green700,
            ),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pickup;
    final diffRatio = ((_weighedKg - p.declaredKg).abs() / p.declaredKg);
    final needsNote = diffRatio >= 0.20;
    final verifiedCategory = !_isSorted ? WasteCategory.unsorted : p.category;
    final finalInr = (_weighedKg * verifiedCategory.rateInrPerKg).round();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Verify ${p.id} · ${p.sellerName}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'QR ${p.qrToken} · Booked ${p.declaredKg.toStringAsFixed(1)} kg',
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: ThreadLoopColors.muted,
              ),
            ),
            const SizedBox(height: 14),
            KgStepper(
              value: _weighedKg,
              onChanged: (v) => setState(() {
                _weighedKg = v;
                _verified = false;
                _paymentApproved = false;
              }),
            ),
            const SizedBox(height: 12),
            if (p.category != WasteCategory.unsorted)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Sorted (as declared)'),
                subtitle: const Text(
                    'Turn off to downgrade to Unsorted (₹22/kg). Upgrades require admin.'),
                value: _isSorted,
                onChanged: (v) => setState(() {
                  _isSorted = v;
                  _verified = false;
                  _paymentApproved = false;
                }),
              ),
            if (needsNote) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ThreadLoopColors.attentionBg,
                  borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                ),
                child: const Text(
                  'Weight differs by 20% or more from booking. A note is required.',
                  style: TextStyle(
                    color: ThreadLoopColors.attentionText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _noteCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Reason for weight difference',
                  filled: true,
                  fillColor: ThreadLoopColors.white,
                ),
              ),
            ],
            const SizedBox(height: 12),
            WeighSlipCard(
              idLabel: p.id,
              kg: _weighedKg,
              rateInr: verifiedCategory.rateInrPerKg,
              totalInr: finalInr,
              categoryLabel: verifiedCategory.label,
              isVerified: _verified,
            ),
            const SizedBox(height: 14),
            if (_paymentApproved)
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton.icon(
                  onPressed: () {
                    ThreadLoopStore.instance.collectPickup(p);
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${p.id} marked Collected')),
                    );
                  },
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text(
                    'Collected',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: ThreadLoopColors.green700,
                  ),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton(
                        onPressed: (needsNote && _noteCtrl.text.trim().isEmpty)
                            ? null
                            : () {
                                ThreadLoopStore.instance.verifyPickupDetails(
                                  pickup: p,
                                  verifiedKg: _weighedKg,
                                  isSorted: _isSorted,
                                  note: _noteCtrl.text.trim(),
                                );
                                setState(() {
                                  _verified = true;
                                });
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: _verified
                              ? ThreadLoopColors.forest800
                              : ThreadLoopColors.green700,
                        ),
                        child: Text(
                          _verified ? 'Verified ✓' : 'Verify',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton(
                        onPressed: _verified
                            ? () =>
                                _openPaymentApprovalPopup(context, p, finalInr)
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: ThreadLoopColors.green700,
                          disabledBackgroundColor: ThreadLoopColors.line,
                          disabledForegroundColor: ThreadLoopColors.muted,
                        ),
                        child: const Text(
                          'Payment',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: () => _confirmReject(context, p),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ThreadLoopColors.problemText,
                  side: const BorderSide(color: ThreadLoopColors.problemText),
                ),
                child: const Text('Mark Rejected'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
