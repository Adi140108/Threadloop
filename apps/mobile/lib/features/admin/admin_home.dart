import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../models/threadloop_models.dart';
import '../../services/threadloop_store.dart';
import '../../widgets/design_components.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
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
                const Text('ThreadLoop Admin',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text(
                  store.isDemoMode
                      ? 'Operations · Demo Mode'
                      : 'Operations Console',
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
            children: [
              _AdminOverviewTab(),
              _AdminPoolsTab(),
              _AdminVerifyAndRatesTab(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            backgroundColor: ThreadLoopColors.white,
            indicatorColor: ThreadLoopColors.mint100,
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon:
                    Icon(Icons.dashboard, color: ThreadLoopColors.green700),
                label: 'Overview',
              ),
              NavigationDestination(
                icon: Icon(Icons.hub_outlined),
                selectedIcon: Icon(Icons.hub, color: ThreadLoopColors.green700),
                label: 'Pools',
              ),
              NavigationDestination(
                icon: Icon(Icons.verified_user_outlined),
                selectedIcon:
                    Icon(Icons.verified_user, color: ThreadLoopColors.green700),
                label: 'Rates & Docs',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AdminOverviewTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final bookedKg =
            store.pickups.fold<double>(0, (s, p) => s + p.declaredKg);
        final collectedKg = store.pickups
            .where((p) => p.verifiedKg != null)
            .fold<double>(0, (s, p) => s + p.verifiedKg!);
        final lotsKg = store.lots.fold<double>(0, (s, l) => s + l.kgReceived);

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
                  _kpi('BOOKED', '${bookedKg.toStringAsFixed(0)} kg'),
                  _kpi('DISPATCHED', '${collectedKg.toStringAsFixed(0)} kg'),
                  _kpi('LOTS IN', '${lotsKg.toStringAsFixed(0)} kg'),
                ],
              ),
            ),
            if (store.adminNotifications.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Notifications',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...store.adminNotifications.map((n) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ThreadLoopColors.mint50,
                      borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                      border: Border.all(color: ThreadLoopColors.mint100),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.notifications_active_outlined,
                            color: ThreadLoopColors.green700, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(n.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13)),
                              Text(n.subtitle,
                                  style: const TextStyle(
                                      color: ThreadLoopColors.muted,
                                      fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
            const SizedBox(height: 16),
            const Text('Output Batches (from Recyclers)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ...store.batches.map((b) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ThreadLoopColors.white,
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                    border: Border.all(color: ThreadLoopColors.line),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${b.outputBatchNumber} · ${b.itemMade}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Input: ${b.inputBatchNumber} · Qty: ${b.outputKg.toStringAsFixed(1)} kg',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                color: ThreadLoopColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const StatusChip(label: 'Generated', tone: StatusTone.ok),
                    ],
                  ),
                )),
            const SizedBox(height: 16),
            const Text('Recent pickups',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ...store.pickups.map((p) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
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
                          Text('${p.id} · ${p.sellerName}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text(
                            '${(p.verifiedKg ?? p.declaredKg).toStringAsFixed(1)} kg · ₹${p.finalInr ?? p.estInr}',
                            style: const TextStyle(
                                fontFamily: 'monospace',
                                color: ThreadLoopColors.muted,
                                fontSize: 13),
                          ),
                        ],
                      ),
                      StatusChip(
                        label: p.status.label,
                        tone: (p.status == PickupStatus.collected ||
                                p.status == PickupStatus.dispatched)
                            ? StatusTone.ok
                            : p.status == PickupStatus.rejected
                                ? StatusTone.problem
                                : StatusTone.progress,
                      ),
                    ],
                  ),
                )),
          ],
        );
      },
    );
  }

  Widget _kpi(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  const TextStyle(color: ThreadLoopColors.mist, fontSize: 11)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'monospace',
              color: ThreadLoopColors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminPoolsTab extends StatelessWidget {
  StatusTone _tone(PoolStatus status) => switch (status) {
        PoolStatus.open => StatusTone.idle,
        PoolStatus.ready => StatusTone.attention,
        PoolStatus.waitingForDispatch => StatusTone.attention,
        PoolStatus.dispatched => StatusTone.progress,
        PoolStatus.declined => StatusTone.problem,
        PoolStatus.delivered => StatusTone.ok,
      };

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: () => _openCreatePoolDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Create Pool (Set Rate & Item Made)'),
                style: FilledButton.styleFrom(
                  backgroundColor: ThreadLoopColors.green700,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ...store.pools.map((pool) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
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
                        Expanded(
                          child: Text('${pool.id} · ${pool.areaCell}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        StatusChip(
                          label: pool.status.label,
                          tone: _tone(pool.status),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Item: ${pool.targetProduct}',
                          style: const TextStyle(
                            color: ThreadLoopColors.muted,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          '₹${pool.rateInrPerKg}/kg',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w700,
                            color: ThreadLoopColors.green700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    PoolBar(
                      totalKg: pool.totalKg,
                      thresholdKg: pool.thresholdKg,
                      color: pool.status == PoolStatus.declined
                          ? ThreadLoopColors.problemText
                          : ThreadLoopColors.green600,
                    ),
                    if (pool.status == PoolStatus.ready) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: FilledButton(
                          onPressed: () {
                            store.respondToPool(pool, true);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(
                                      'Assigned ${pool.id} · Waiting for Collector Dispatch')),
                            );
                          },
                          style: FilledButton.styleFrom(
                              backgroundColor: ThreadLoopColors.green700),
                          child: const Text('Assign & Offer Pool'),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }

  void _openCreatePoolDialog(BuildContext context) {
    final areaCtrl = TextEditingController(text: 'tdr5z · Angeripalayam');
    final kgCtrl = TextEditingController(text: '120');
    final rateCtrl = TextEditingController(text: '32');
    final itemCtrl = TextEditingController(text: 'Recycled Cotton Yarn');
    WasteCategory category = WasteCategory.sortedNatural;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: const Text('Create Pool'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: areaCtrl,
                      decoration: const InputDecoration(labelText: 'Area cell'),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<WasteCategory>(
                      value: category,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: WasteCategory.values
                          .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(c.label),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setModalState(() {
                            category = v;
                            rateCtrl.text = v.rateInrPerKg.toString();
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: kgCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Total kg'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: rateCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Rate (₹/kg)'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: itemCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Item made (auto-selected in Batches)'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    ThreadLoopStore.instance.createPoolByAdmin(
                      areaCell: areaCtrl.text,
                      category: category,
                      totalKg: double.tryParse(kgCtrl.text) ?? 100,
                      thresholdKg: 100,
                      rateInrPerKg: int.tryParse(rateCtrl.text) ?? 25,
                      targetProduct: itemCtrl.text,
                    );
                    Navigator.of(dialogCtx).pop();
                  },
                  style: FilledButton.styleFrom(
                      backgroundColor: ThreadLoopColors.green700),
                  child: const Text('Create'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _AdminVerifyAndRatesTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final verified = store.recyclerVerificationStatus == 'Approved';
        final productsText = store.recyclerProductsMade
            .map((p) => '${p.name} (₹${p.priceInr})')
            .join(', ');

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Category rates (₹/kg)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ...WasteCategory.values.map((c) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ThreadLoopColors.white,
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                    border: Border.all(color: ThreadLoopColors.line),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(c.label,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('₹${c.rateInrPerKg}/kg',
                          style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: ThreadLoopColors.green700)),
                    ],
                  ),
                )),
            const SizedBox(height: 16),
            const Text('Recycler License & Verification',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Container(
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
                      const Text('GreenWeave Spinning Mills',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      StatusChip(
                        label: store.recyclerVerificationStatus,
                        tone: verified ? StatusTone.ok : StatusTone.attention,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'License No: ${store.recyclerLicenseNo}',
                    style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: ThreadLoopColors.ink),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'B2 PDF: ${store.recyclerLicenseB2Key}',
                    style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: ThreadLoopColors.muted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Products: $productsText',
                    style: const TextStyle(
                        color: ThreadLoopColors.muted, fontSize: 12),
                  ),
                  if (!verified) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: FilledButton(
                        onPressed: () =>
                            store.setRecyclerVerificationStatus('Approved'),
                        style: FilledButton.styleFrom(
                            backgroundColor: ThreadLoopColors.green700),
                        child: const Text('Verify & Approve Recycler'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Field Collectors',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                FilledButton.icon(
                  onPressed: () => _openCreateCollectorDialog(context),
                  icon: const Icon(Icons.person_add_alt_1, size: 16),
                  label: const Text('Create Collector'),
                  style: FilledButton.styleFrom(
                    backgroundColor: ThreadLoopColors.green700,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...store.collectors.map((c) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ThreadLoopColors.white,
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                    border: Border.all(color: ThreadLoopColors.line),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: ThreadLoopColors.mint50,
                        child: Icon(Icons.local_shipping_outlined,
                            color: ThreadLoopColors.green700, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            Text(
                              '${c.email} · ${c.phone}',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                                color: ThreadLoopColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const StatusChip(label: 'Active', tone: StatusTone.ok),
                    ],
                  ),
                )),
          ],
        );
      },
    );
  }

  void _openCreateCollectorDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Text('Create Collector Account'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty ||
                    emailCtrl.text.trim().isEmpty ||
                    passCtrl.text.length < 6) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text(
                            'Enter name, email, and password (min 6 chars).')),
                  );
                  return;
                }
                final err =
                    await ThreadLoopStore.instance.createCollectorAccount(
                  name: nameCtrl.text,
                  phone: phoneCtrl.text,
                  email: emailCtrl.text,
                  password: passCtrl.text,
                );
                if (!context.mounted) return;
                Navigator.of(dialogCtx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(err ?? 'Collector account created'),
                  ),
                );
              },
              style: FilledButton.styleFrom(
                  backgroundColor: ThreadLoopColors.green700),
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
  }
}
