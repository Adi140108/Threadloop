import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../models/threadloop_models.dart';
import '../../services/threadloop_store.dart';
import '../../widgets/design_components.dart';
import '../../widgets/shop_tab.dart';

class NgoHomeScreen extends StatefulWidget {
  const NgoHomeScreen({super.key});

  @override
  State<NgoHomeScreen> createState() => _NgoHomeScreenState();
}

class _NgoHomeScreenState extends State<NgoHomeScreen> {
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
                  store.isDemoMode ? 'NGO · Demo Mode' : 'NGO',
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
              _OffersTab(),
              _NgoNeedsTab(),
              ShopTab(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            backgroundColor: ThreadLoopColors.white,
            indicatorColor: ThreadLoopColors.mint100,
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.volunteer_activism_outlined),
                selectedIcon: Icon(Icons.volunteer_activism,
                    color: ThreadLoopColors.green700),
                label: 'Donation Offers',
              ),
              NavigationDestination(
                icon: Icon(Icons.tune_outlined),
                selectedIcon:
                    Icon(Icons.tune, color: ThreadLoopColors.green700),
                label: 'Clothing Needs',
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

class _OffersTab extends StatelessWidget {
  const _OffersTab();

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    final offers = store.donations;

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: offers.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final d = offers[index];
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
                    d.id,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w700,
                      color: ThreadLoopColors.muted,
                    ),
                  ),
                  StatusChip(
                    label: d.status.label,
                    tone: d.status == DonationStatus.received
                        ? StatusTone.ok
                        : StatusTone.progress,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                d.garmentType,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                '${d.donorName} · ${d.quantityPieces} pcs · Sizes ${d.sizes}',
                style: const TextStyle(
                    color: ThreadLoopColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(d.condition,
                  style: const TextStyle(
                      color: ThreadLoopColors.ink, fontSize: 13)),
              const SizedBox(height: 12),
              if (d.status == DonationStatus.offered)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () {
                      store.acceptDonation(d);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Accepted donation ${d.id}')),
                      );
                    },
                    style: FilledButton.styleFrom(
                        backgroundColor: ThreadLoopColors.green700),
                    child: const Text('Accept Donation Offer'),
                  ),
                )
              else if (d.status == DonationStatus.accepted)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () {
                      store.confirmDonationReceipt(d);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text('Receipt ${d.receiptCode} generated')),
                      );
                    },
                    style: FilledButton.styleFrom(
                        backgroundColor: ThreadLoopColors.green700),
                    child: const Text('Confirm Receipt & Generate PDF'),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: ThreadLoopColors.mint50,
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                  ),
                  child: Text(
                    'Receipt ${d.receiptCode} stored in Backblaze B2',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: ThreadLoopColors.green700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _NgoNeedsTab extends StatefulWidget {
  const _NgoNeedsTab();

  @override
  State<_NgoNeedsTab> createState() => _NgoNeedsTabState();
}

class _NgoNeedsTabState extends State<_NgoNeedsTab> {
  late final TextEditingController _needsCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _radiusCtrl;

  @override
  void initState() {
    super.initState();
    final store = ThreadLoopStore.instance;
    _needsCtrl = TextEditingController(text: store.ngoNeedsSummary);
    _qtyCtrl = TextEditingController(text: store.ngoMonthlyTarget.toString());
    _radiusCtrl =
        TextEditingController(text: store.ngoServiceRadiusKm.toString());
  }

  @override
  void dispose() {
    _needsCtrl.dispose();
    _qtyCtrl.dispose();
    _radiusCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
              const Text('Registered clothing needs',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              TextField(
                controller: _needsCtrl,
                decoration:
                    const InputDecoration(labelText: 'Garment types & sizes'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _qtyCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Monthly qty (pcs)'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _radiusCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Service radius (km)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () {
                    final store = ThreadLoopStore.instance;
                    store.ngoNeedsSummary = _needsCtrl.text.trim();
                    store.ngoMonthlyTarget =
                        int.tryParse(_qtyCtrl.text) ?? 300;
                    store.ngoServiceRadiusKm =
                        int.tryParse(_radiusCtrl.text) ?? 25;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('NGO needs updated')),
                    );
                  },
                  style: FilledButton.styleFrom(
                      backgroundColor: ThreadLoopColors.green700),
                  child: const Text('Save Clothing Needs'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
