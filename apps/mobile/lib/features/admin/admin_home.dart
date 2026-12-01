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
            children: const [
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
  const _AdminOverviewTab();

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    final bookedKg =
        store.pickups.fold<double>(0, (s, p) => s + p.declaredKg);
    final collectedKg = store.pickups
        .where((p) => p.verifiedKg != null)
        .fold<double>(0, (s, p) => s + p.verifiedKg!);
    final recycledKg =
        store.batches.fold<double>(0, (s, b) => s + b.outputKg);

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
              _kpi('COLLECTED', '${collectedKg.toStringAsFixed(0)} kg'),
              _kpi('RECYCLED', '${recycledKg.toStringAsFixed(0)} kg'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text('Recent pickups & payouts',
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
                          style: const TextStyle(fontWeight: FontWeight.w600)),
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
                    tone: p.status == PickupStatus.dispatched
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
  const _AdminPoolsTab();

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: store.pools.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final pool = store.pools[index];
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
                  Text('${pool.id} · ${pool.areaCell}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  StatusChip(
                    label: pool.status.label,
                    tone: pool.status == PoolStatus.ready
                        ? StatusTone.attention
                        : StatusTone.ok,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              PoolBar(
                totalKg: pool.totalKg,
                thresholdKg: pool.thresholdKg,
                color: ThreadLoopColors.green600,
              ),
              if (pool.status == PoolStatus.ready) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    onPressed: () {
                      store.respondToPool(pool, true);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(
                                'Dispatched ${pool.id} to GreenWeave Spinning + Karthik')),
                      );
                    },
                    style: FilledButton.styleFrom(
                        backgroundColor: ThreadLoopColors.green700),
                    child: const Text('Assign Recycler & Collector · Dispatch'),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _AdminVerifyAndRatesTab extends StatefulWidget {
  const _AdminVerifyAndRatesTab();

  @override
  State<_AdminVerifyAndRatesTab> createState() =>
      _AdminVerifyAndRatesTabState();
}

class _AdminVerifyAndRatesTabState extends State<_AdminVerifyAndRatesTab> {
  String _recyclerStatus = 'Pending';
  String _ngoStatus = 'Pending';

  @override
  Widget build(BuildContext context) {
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
        const Text('Pending document verifications',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        _docCard(
          title: 'GreenWeave Spinning Mills',
          subtitle: 'Recycler · TNPCB Consent & GST',
          status: _recyclerStatus,
          onApprove: () => setState(() => _recyclerStatus = 'Approved'),
        ),
        const SizedBox(height: 10),
        _docCard(
          title: 'Tiruppur Care Foundation',
          subtitle: 'NGO · Registration & 80G Docs',
          status: _ngoStatus,
          onApprove: () => setState(() => _ngoStatus = 'Approved'),
        ),
      ],
    );
  }

  Widget _docCard({
    required String title,
    required String subtitle,
    required String status,
    required VoidCallback onApprove,
  }) {
    final approved = status == 'Approved';
    return Container(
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
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              StatusChip(
                label: status,
                tone: approved ? StatusTone.ok : StatusTone.attention,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(subtitle,
              style:
                  const TextStyle(color: ThreadLoopColors.muted, fontSize: 13)),
          if (!approved) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: FilledButton(
                onPressed: onApprove,
                style: FilledButton.styleFrom(
                    backgroundColor: ThreadLoopColors.green700),
                child: const Text('Approve Documents'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
