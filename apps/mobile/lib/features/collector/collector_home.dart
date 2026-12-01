import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../models/threadloop_models.dart';
import '../../services/threadloop_store.dart';
import '../../widgets/design_components.dart';

class CollectorHomeScreen extends StatefulWidget {
  const CollectorHomeScreen({super.key});

  @override
  State<CollectorHomeScreen> createState() => _CollectorHomeScreenState();
}

class _CollectorHomeScreenState extends State<CollectorHomeScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: ThreadLoopColors.white,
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
          body: IndexedStack(
            index: _tabIndex,
            children: const [
              _RouteTab(),
              _DeliverPoolTab(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            backgroundColor: ThreadLoopColors.paper,
            indicatorColor: ThreadLoopColors.mint100,
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.route_outlined),
                selectedIcon:
                    Icon(Icons.route, color: ThreadLoopColors.green700),
                label: 'My Route',
              ),
              NavigationDestination(
                icon: Icon(Icons.qr_code_2_outlined),
                selectedIcon:
                    Icon(Icons.qr_code_2, color: ThreadLoopColors.green700),
                label: 'Deliver Pool',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RouteTab extends StatelessWidget {
  const _RouteTab();

  @override
  Widget build(BuildContext context) {
    final pickups = ThreadLoopStore.instance.pickups;

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: pickups.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ThreadLoopColors.mint50,
              borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
              border: Border.all(color: ThreadLoopColors.mint100),
            ),
            child: Row(
              children: [
                const Icon(Icons.alt_route, color: ThreadLoopColors.green700),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'OSRM Route · ${pickups.length} stops in Tiruppur · Tap a stop to scan QR & verify weight.',
                    style: const TextStyle(
                      color: ThreadLoopColors.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final p = pickups[index - 1];
        final isDone = p.status == PickupStatus.dispatched ||
            p.status == PickupStatus.rejected;
        return Container(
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
                  Text(
                    'Stop #$index · ${p.sellerName}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: ThreadLoopColors.ink,
                    ),
                  ),
                  StatusChip(
                    label: p.status.label,
                    tone: p.status == PickupStatus.rejected
                        ? StatusTone.problem
                        : isDone
                            ? StatusTone.ok
                            : StatusTone.attention,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                p.address,
                style: const TextStyle(
                  color: ThreadLoopColors.muted,
                  fontSize: 13,
                ),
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
              if (!isDone) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: () => _openVerifySheet(context, p),
                    icon: const Icon(Icons.qr_code_scanner, size: 18),
                    label: const Text('Scan QR & Verify'),
                    style: FilledButton.styleFrom(
                      backgroundColor: ThreadLoopColors.green700,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(ThreadLoopRadii.sm),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _openVerifySheet(BuildContext context, PickupItem pickup) {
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

class _VerifyPickupSheet extends StatefulWidget {
  const _VerifyPickupSheet({required this.pickup});
  final PickupItem pickup;

  @override
  State<_VerifyPickupSheet> createState() => _VerifyPickupSheetState();
}

class _VerifyPickupSheetState extends State<_VerifyPickupSheet> {
  late double _weighedKg;
  late bool _isSorted;
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _weighedKg = widget.pickup.declaredKg;
    _isSorted = widget.pickup.category != WasteCategory.unsorted;
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pickup;
    final diffRatio = ((_weighedKg - p.declaredKg).abs() / p.declaredKg);
    final needsNote = diffRatio >= 0.20;
    final verifiedCategory =
        !_isSorted ? WasteCategory.unsorted : p.category;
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
              onChanged: (v) => setState(() => _weighedKg = v),
            ),
            const SizedBox(height: 12),
            if (p.category != WasteCategory.unsorted)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Sorted (as declared)'),
                subtitle: const Text(
                    'Turn off to downgrade to Unsorted (₹22/kg). Upgrades require admin.'),
                value: _isSorted,
                onChanged: (v) => setState(() => _isSorted = v),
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
              isVerified: true,
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                onPressed: (needsNote && _noteCtrl.text.trim().isEmpty)
                    ? null
                    : () {
                        ThreadLoopStore.instance.verifyPickup(
                          pickup: p,
                          verifiedKg: _weighedKg,
                          isSorted: _isSorted,
                          note: _noteCtrl.text.trim(),
                        );
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content:
                                Text('${p.id} verified · Final ₹$finalInr'),
                          ),
                        );
                      },
                style: FilledButton.styleFrom(
                  backgroundColor: ThreadLoopColors.green700,
                ),
                child: const Text(
                  'Verify & Dispatch',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: () {
                  final reason = _noteCtrl.text.trim().isEmpty
                      ? 'Contaminated / mismatch at pickup'
                      : _noteCtrl.text.trim();
                  ThreadLoopStore.instance.rejectPickup(
                    pickup: p,
                    reason: reason,
                  );
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${p.id} marked Rejected')),
                  );
                },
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

class _DeliverPoolTab extends StatelessWidget {
  const _DeliverPoolTab();

  @override
  Widget build(BuildContext context) {
    final pools = ThreadLoopStore.instance.pools;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: pools.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final pool = pools[index];
        return Container(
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
                    'Pool ${pool.id}',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  StatusChip(
                    label: pool.status.label,
                    tone: pool.status == PoolStatus.delivered
                        ? StatusTone.ok
                        : StatusTone.progress,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${pool.areaCell} · ${pool.pickupIds.length} pickups',
                style: const TextStyle(color: ThreadLoopColors.muted),
              ),
              const SizedBox(height: 12),
              PoolBar(
                totalKg: pool.totalKg,
                thresholdKg: pool.thresholdKg,
                color: ThreadLoopColors.cottonFill,
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ThreadLoopColors.mint50,
                  borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.qr_code_2,
                        color: ThreadLoopColors.green700, size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Gate QR: ${pool.qrToken}\nShow at recycler gate to create lot.',
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: ThreadLoopColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
