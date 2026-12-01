import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../models/threadloop_models.dart';
import '../../services/threadloop_store.dart';
import '../../widgets/design_components.dart';

class RecyclerHomeScreen extends StatefulWidget {
  const RecyclerHomeScreen({super.key});

  @override
  State<RecyclerHomeScreen> createState() => _RecyclerHomeScreenState();
}

class _RecyclerHomeScreenState extends State<RecyclerHomeScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: ThreadLoopColors.paper,
          appBar: AppBar(
            backgroundColor: ThreadLoopColors.forest900,
            foregroundColor: ThreadLoopColors.white,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.userOrg,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
                Text(
                  'Recycler · Green Score ${store.greenScore}/100',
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
              _PoolsAndGateTab(),
              _LotsAndBatchesTab(),
              _MassBalanceTab(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            backgroundColor: ThreadLoopColors.white,
            indicatorColor: ThreadLoopColors.mint100,
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.layers_outlined),
                selectedIcon:
                    Icon(Icons.layers, color: ThreadLoopColors.green700),
                label: 'Pools & Gate',
              ),
              NavigationDestination(
                icon: Icon(Icons.precision_manufacturing_outlined),
                selectedIcon: Icon(Icons.precision_manufacturing,
                    color: ThreadLoopColors.green700),
                label: 'Batches',
              ),
              NavigationDestination(
                icon: Icon(Icons.balance_outlined),
                selectedIcon:
                    Icon(Icons.balance, color: ThreadLoopColors.green700),
                label: 'Mass Balance',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PoolsAndGateTab extends StatelessWidget {
  const _PoolsAndGateTab();

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: ThreadLoopColors.forest900,
            borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('FREE CAPACITY',
                        style: TextStyle(
                            color: ThreadLoopColors.mist, fontSize: 11)),
                    const SizedBox(height: 4),
                    Text(
                      '${store.recyclerFreeCapacityKg.toStringAsFixed(0)} kg',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        color: ThreadLoopColors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('MIN LOT',
                        style: TextStyle(
                            color: ThreadLoopColors.mist, fontSize: 11)),
                    const SizedBox(height: 4),
                    Text(
                      '${store.recyclerMinLotKg.toStringAsFixed(0)} kg',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        color: ThreadLoopColors.mint300,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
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
          'Offered & incoming pools',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ...store.pools.map((pool) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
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
                      '${pool.id} · ${pool.areaCell}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    StatusChip(
                      label: pool.status.label,
                      tone: pool.status == PoolStatus.delivered
                          ? StatusTone.ok
                          : StatusTone.progress,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(pool.category.label,
                    style: const TextStyle(
                        color: ThreadLoopColors.muted, fontSize: 13)),
                const SizedBox(height: 10),
                PoolBar(
                  totalKg: pool.totalKg,
                  thresholdKg: pool.thresholdKg,
                  color: ThreadLoopColors.green600,
                ),
                const SizedBox(height: 12),
                if (pool.status == PoolStatus.ready &&
                    pool.recyclerAccepted == null)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => store.respondToPool(pool, false),
                          child: const Text('Decline'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => store.respondToPool(pool, true),
                          style: FilledButton.styleFrom(
                            backgroundColor: ThreadLoopColors.green700,
                          ),
                          child: const Text('Accept Pool'),
                        ),
                      ),
                    ],
                  )
                else if (pool.status == PoolStatus.dispatched)
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton.icon(
                      onPressed: () => _openGateReceiveDialog(context, pool),
                      icon: const Icon(Icons.qr_code_scanner, size: 18),
                      label: const Text('Gate Scan · Receive Lot'),
                      style: FilledButton.styleFrom(
                        backgroundColor: ThreadLoopColors.green700,
                      ),
                    ),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  void _openGateReceiveDialog(BuildContext context, PoolItem pool) {
    double kg = pool.totalKg;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: ThreadLoopColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(ThreadLoopRadii.lg)),
      ),
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Gate Scan · ${pool.id}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('Pool QR: ${pool.qrToken}',
                      style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: ThreadLoopColors.muted)),
                  const SizedBox(height: 14),
                  KgStepper(
                    value: kg,
                    onChanged: (v) => setModalState(() => kg = v),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: () {
                        final lot =
                            ThreadLoopStore.instance.receivePoolAtGate(pool, kg);
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(
                                  'Lot ${lot.id} created (${lot.kgReceived.toStringAsFixed(1)} kg)')),
                        );
                      },
                      style: FilledButton.styleFrom(
                          backgroundColor: ThreadLoopColors.green700),
                      child: const Text('Confirm Gate Receipt & Create Lot'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _LotsAndBatchesTab extends StatefulWidget {
  const _LotsAndBatchesTab();

  @override
  State<_LotsAndBatchesTab> createState() => _LotsAndBatchesTabState();
}

class _LotsAndBatchesTabState extends State<_LotsAndBatchesTab> {
  String _outputType = 'yarn';
  final _usedCtrl = TextEditingController(text: '15');
  final _outCtrl = TextEditingController(text: '13');
  final _rejectCtrl = TextEditingController(text: '2');
  final _destCtrl =
      TextEditingController(text: 'Authorised co-processing handler');

  @override
  void dispose() {
    _usedCtrl.dispose();
    _outCtrl.dispose();
    _rejectCtrl.dispose();
    _destCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    final availableLots =
        store.lots.where((l) => l.kgRemaining > 0).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (availableLots.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ThreadLoopColors.white,
              borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
              border: Border.all(color: ThreadLoopColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Record batch from ${availableLots.first.id} (${availableLots.first.kgRemaining.toStringAsFixed(1)} kg left)',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['yarn', 'fabric', 'product'].map((type) {
                    return ChoiceChip(
                      label: Text(type.toUpperCase()),
                      selected: _outputType == type,
                      selectedColor: ThreadLoopColors.mint100,
                      onSelected: (_) => setState(() => _outputType = type),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _usedCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Lot kg used'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _outCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Output kg'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _rejectCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Reject kg'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _destCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Reject destination'),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () {
                      final lot = availableLots.first;
                      final used = double.tryParse(_usedCtrl.text) ?? 10;
                      if (used > lot.kgRemaining) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content:
                                  Text('Input kg cannot exceed lot remaining kg.')),
                        );
                        return;
                      }
                      final batch = store.recordBatch(
                        lot: lot,
                        kgUsed: used,
                        outputType: _outputType,
                        outputKg: double.tryParse(_outCtrl.text) ?? 8,
                        rejectKg: double.tryParse(_rejectCtrl.text) ?? 2,
                        rejectDestination: _destCtrl.text.trim(),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Recorded batch ${batch.id}')),
                      );
                    },
                    style: FilledButton.styleFrom(
                        backgroundColor: ThreadLoopColors.green700),
                    child: const Text('Record Output Batch'),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        const Text('Output batches',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        ...store.batches.map((b) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ThreadLoopColors.white,
                borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                border: Border.all(color: ThreadLoopColors.line),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${b.id} · ${b.outputType.toUpperCase()}',
                          style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(
                        'From ${b.lotId} · ${b.kgUsed.toStringAsFixed(1)} kg in → ${b.outputKg.toStringAsFixed(1)} kg out',
                        style: const TextStyle(
                            color: ThreadLoopColors.muted, fontSize: 13),
                      ),
                    ],
                  ),
                  StatusChip(
                    label: '${b.rejectKg.toStringAsFixed(1)} kg rej.',
                    tone: StatusTone.idle,
                  ),
                ],
              ),
            )),
      ],
    );
  }
}

class _MassBalanceTab extends StatelessWidget {
  const _MassBalanceTab();

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    final kgIn = store.lots.fold<double>(0, (s, l) => s + l.kgReceived);
    final kgOut = store.batches.fold<double>(0, (s, b) => s + b.outputKg);
    final kgReject = store.batches.fold<double>(0, (s, b) => s + b.rejectKg);
    final lossPct =
        kgIn > 0 ? ((1 - ((kgOut + kgReject) / kgIn)) * 100).clamp(0, 100) : 0.0;
    final flagged = lossPct > 20;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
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
                  const Text('Monthly Mass Balance',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  StatusChip(
                    label: flagged ? 'Flagged (>20%)' : 'Clean',
                    tone: flagged ? StatusTone.problem : StatusTone.ok,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _metricRow('Lots received (kgIn)', '${kgIn.toStringAsFixed(1)} kg'),
              _metricRow(
                  'Batch output (kgOut)', '${kgOut.toStringAsFixed(1)} kg'),
              _metricRow(
                  'Declared rejects', '${kgReject.toStringAsFixed(1)} kg'),
              const Divider(height: 20),
              _metricRow('Unexplained loss', '${lossPct.toStringAsFixed(1)}%'),
              _metricRow('Green Score', '${store.greenScore} / 100'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metricRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: ThreadLoopColors.muted)),
          Text(value,
              style: const TextStyle(
                  fontFamily: 'monospace', fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
