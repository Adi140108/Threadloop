import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../models/threadloop_models.dart';
import '../../services/threadloop_store.dart';
import '../../widgets/design_components.dart';
import '../../widgets/shop_tab.dart';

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
              const ShopTab(),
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
              NavigationDestination(
                icon: Icon(Icons.storefront_outlined),
                selectedIcon:
                    Icon(Icons.storefront, color: ThreadLoopColors.green700),
                label: 'Shop',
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Notifications',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  TextButton(
                    onPressed: store.clearAdminNotifications,
                    child: const Text('Clear all'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...store.adminNotifications.map((n) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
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
                        IconButton(
                          tooltip: 'Delete notification',
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 20,
                            color: ThreadLoopColors.problemText,
                          ),
                          onPressed: () => store.deleteAdminNotification(n),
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
            Container(
              height: 164,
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
                      painter: _AdminMapGridPainter(),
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
                                borderRadius:
                                    BorderRadius.circular(ThreadLoopRadii.pill),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.map_outlined,
                                      size: 14,
                                      color: ThreadLoopColors.mint300),
                                  SizedBox(width: 6),
                                  Text(
                                    'Map Placeholder',
                                    style: TextStyle(
                                      color: ThreadLoopColors.mint300,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${store.pools.length} pools',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                color: ThreadLoopColors.mint300,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Cluster & Pool Coverage Map',
                              style: TextStyle(
                                color: ThreadLoopColors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Tiruppur Textile Cluster · Live map integration placeholder',
                              style: TextStyle(
                                color: ThreadLoopColors.mist,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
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
                            rateCtrl.text = ThreadLoopStore.instance
                                .rateFor(v)
                                .toString();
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
            ...WasteCategory.values.map((c) {
              final currentRate = store.rateFor(c);
              return InkWell(
                borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                onTap: () => _openEditRateDialog(context, c, currentRate),
                child: Container(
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
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('₹$currentRate/kg',
                              style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: ThreadLoopColors.green700)),
                          const SizedBox(width: 8),
                          const Icon(Icons.edit_outlined,
                              size: 18, color: ThreadLoopColors.muted),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
            const Text('Recycler License & Verification',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
              onTap: () => _openRecyclerLicenseSheet(context),
              child: Container(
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
                          child: Text(store.recyclerFactoryName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        StatusChip(
                          label: store.recyclerVerificationStatus,
                          tone: verified
                              ? StatusTone.ok
                              : store.recyclerVerificationStatus == 'Rejected'
                                  ? StatusTone.problem
                                  : StatusTone.attention,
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
                      'PDF: ${store.recyclerLicensePdfName} (${store.recyclerLicenseB2Key})',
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
                    const SizedBox(height: 10),
                    const Row(
                      children: [
                        Icon(Icons.picture_as_pdf_outlined,
                            size: 16, color: ThreadLoopColors.green700),
                        SizedBox(width: 6),
                        Text(
                          'Tap to view PDF & Approve / Reject',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: ThreadLoopColors.green700,
                          ),
                        ),
                        Spacer(),
                        Icon(Icons.chevron_right,
                            size: 18, color: ThreadLoopColors.muted),
                      ],
                    ),
                  ],
                ),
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
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Remove collector',
                        icon: const Icon(
                          Icons.delete_outline,
                          color: ThreadLoopColors.problemText,
                        ),
                        onPressed: () => _confirmRemoveCollector(context, c),
                      ),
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

  void _openEditRateDialog(
      BuildContext context, WasteCategory category, int currentRate) {
    final ctrl = TextEditingController(text: currentRate.toString());
    showDialog<void>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text('Edit Rate · ${category.label}'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Rate (₹/kg)',
            prefixText: '₹ ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(ctrl.text.trim());
              if (parsed != null && parsed > 0) {
                ThreadLoopStore.instance.updateCategoryRate(category, parsed);
              }
              Navigator.of(dCtx).pop();
            },
            style: FilledButton.styleFrom(
                backgroundColor: ThreadLoopColors.green700),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _confirmRemoveCollector(BuildContext context, CollectorAccount c) {
    showDialog<void>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Remove Collector?'),
        content: Text(
          'Remove ${c.name} (${c.email}) from Field Collectors?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ThreadLoopStore.instance.removeCollector(c);
              Navigator.of(dCtx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Removed ${c.name}')),
              );
            },
            style: FilledButton.styleFrom(
                backgroundColor: ThreadLoopColors.problemText),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  void _openRecyclerLicenseSheet(BuildContext context) {
    final store = ThreadLoopStore.instance;
    final productsText = store.recyclerProductsMade
        .map((p) => '${p.name} (₹${p.priceInr})')
        .join(', ');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ThreadLoopColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(ThreadLoopRadii.lg)),
      ),
      builder: (sCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    store.recyclerFactoryName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: ThreadLoopColors.ink,
                    ),
                  ),
                ),
                StatusChip(
                  label: store.recyclerVerificationStatus,
                  tone: store.recyclerVerificationStatus == 'Approved'
                      ? StatusTone.ok
                      : store.recyclerVerificationStatus == 'Rejected'
                          ? StatusTone.problem
                          : StatusTone.attention,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'License No: ${store.recyclerLicenseNo}',
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Address: ${store.recyclerFactoryAddress}',
              style: const TextStyle(color: ThreadLoopColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              'PDF File: ${store.recyclerLicensePdfName}',
              style: const TextStyle(color: ThreadLoopColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              'B2 Key: ${store.recyclerLicenseB2Key}',
              style: const TextStyle(
                fontFamily: 'monospace',
                color: ThreadLoopColors.muted,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Products Made: $productsText',
              style: const TextStyle(color: ThreadLoopColors.ink, fontSize: 13),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _InAppPdfViewerPage(
                        title: store.recyclerLicensePdfName,
                        pdfPath: store.recyclerLicensePdfPath,
                        factoryName: store.recyclerFactoryName,
                        licenseNo: store.recyclerLicenseNo,
                        b2Key: store.recyclerLicenseB2Key,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('View License PDF in App'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ThreadLoopColors.forest900,
                  side: const BorderSide(color: ThreadLoopColors.forest900),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () {
                        store.setRecyclerVerificationStatus('Rejected');
                        Navigator.of(sCtx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Recycler license rejected')),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ThreadLoopColors.problemText,
                        side: const BorderSide(
                            color: ThreadLoopColors.problemText),
                      ),
                      child: const Text('Reject'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: () {
                        store.setRecyclerVerificationStatus('Approved');
                        Navigator.of(sCtx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Recycler license approved')),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: ThreadLoopColors.green700,
                      ),
                      child: const Text('Approve'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminMapGridPainter extends CustomPainter {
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

    final zonePaint = Paint()
      ..color = ThreadLoopColors.mint300.withOpacity(0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(Offset(size.width * 0.28, size.height * 0.62), 28, zonePaint);
    canvas.drawCircle(Offset(size.width * 0.68, size.height * 0.48), 36, zonePaint);

    final pinPaint = Paint()..color = ThreadLoopColors.mint300;
    canvas.drawCircle(Offset(size.width * 0.28, size.height * 0.62), 5, pinPaint);
    canvas.drawCircle(Offset(size.width * 0.68, size.height * 0.48), 5, pinPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _InAppPdfViewerPage extends StatefulWidget {
  const _InAppPdfViewerPage({
    required this.title,
    required this.pdfPath,
    required this.factoryName,
    required this.licenseNo,
    required this.b2Key,
  });

  final String title;
  final String? pdfPath;
  final String factoryName;
  final String licenseNo;
  final String b2Key;

  @override
  State<_InAppPdfViewerPage> createState() => _InAppPdfViewerPageState();
}

class _InAppPdfViewerPageState extends State<_InAppPdfViewerPage> {
  static const _channel = MethodChannel('com.threadloop.mobile/pdf');
  Uint8List? _pageBytes;
  int _pageIndex = 0;
  int _pageCount = 1;
  bool _loading = true;
  String? _fallbackNote;

  @override
  void initState() {
    super.initState();
    _loadPage(0);
  }

  Future<void> _loadPage(int index) async {
    final path = widget.pdfPath;
    if (path == null || path.isEmpty || !File(path).existsSync()) {
      setState(() {
        _loading = false;
        _fallbackNote =
            'Showing in-app certificate preview (upload a local PDF in Recycler Profile to inspect raw PDF pages).';
      });
      return;
    }

    setState(() => _loading = true);
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'renderPage',
        {'path': path, 'pageIndex': index},
      );
      if (!mounted) return;
      final bytes = res?['bytes'] as Uint8List?;
      final count = (res?['pageCount'] as int?) ?? 1;
      setState(() {
        _pageBytes = bytes;
        _pageCount = count;
        _pageIndex = index.clamp(0, count - 1);
        _loading = false;
        _fallbackNote = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _fallbackNote = 'Could not render PDF page: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThreadLoopColors.paper,
      appBar: AppBar(
        backgroundColor: ThreadLoopColors.forest900,
        foregroundColor: ThreadLoopColors.white,
        title: Text(widget.title, overflow: TextOverflow.ellipsis),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _pageBytes != null
              ? Column(
                  children: [
                    Expanded(
                      child: InteractiveViewer(
                        minScale: 0.8,
                        maxScale: 4.0,
                        child: Center(
                          child: Container(
                            margin: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: ThreadLoopColors.white,
                              border:
                                  Border.all(color: ThreadLoopColors.lineStrong),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x18000000),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Image.memory(_pageBytes!, fit: BoxFit.contain),
                          ),
                        ),
                      ),
                    ),
                    if (_pageCount > 1)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        color: ThreadLoopColors.white,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            OutlinedButton(
                              onPressed: _pageIndex > 0
                                  ? () => _loadPage(_pageIndex - 1)
                                  : null,
                              child: const Text('Previous'),
                            ),
                            Text(
                              'Page ${_pageIndex + 1} of $_pageCount',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            OutlinedButton(
                              onPressed: _pageIndex < _pageCount - 1
                                  ? () => _loadPage(_pageIndex + 1)
                                  : null,
                              child: const Text('Next'),
                            ),
                          ],
                        ),
                      ),
                  ],
                )
              : Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: ThreadLoopColors.white,
                        borderRadius:
                            BorderRadius.circular(ThreadLoopRadii.md),
                        border: Border.all(color: ThreadLoopColors.lineStrong),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.verified_user_outlined,
                                  color: ThreadLoopColors.green700, size: 24),
                              SizedBox(width: 8),
                              Text(
                                'RECYCLER LICENSE DOCUMENT',
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: ThreadLoopColors.forest900,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Text(
                            'Facility: ${widget.factoryName}',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'License Number: ${widget.licenseNo}',
                            style: const TextStyle(
                                fontFamily: 'monospace', fontSize: 13),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Document File: ${widget.title}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Storage Key: ${widget.b2Key}',
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11,
                              color: ThreadLoopColors.muted,
                            ),
                          ),
                          if (_fallbackNote != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: ThreadLoopColors.mint50,
                                borderRadius: BorderRadius.circular(
                                    ThreadLoopRadii.sm),
                              ),
                              child: Text(
                                _fallbackNote!,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: ThreadLoopColors.muted),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }
}
