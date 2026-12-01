import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme/app_theme.dart';
import '../models/threadloop_models.dart';
import '../services/threadloop_store.dart';
import 'design_components.dart';

class ShopTab extends StatelessWidget {
  const ShopTab({super.key});

  Future<void> _openEcommerceWebsite(BuildContext context) async {
    final uri = Uri.parse('https://threadloop-shop.vercel.app/');
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Could not open E-Commerce Website (threadloop-shop.vercel.app)'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final divertedPickupsKg = store.pickups
            .where((p) =>
                p.status == PickupStatus.collected ||
                p.status == PickupStatus.dispatched)
            .fold<double>(0, (sum, p) => sum + (p.verifiedKg ?? p.declaredKg));
        final receivedLotsKg =
            store.lots.fold<double>(0, (sum, l) => sum + l.kgReceived);
        final clothSavedKg = divertedPickupsKg + receivedLotsKg;

        // ~3.6 kg CO2e saved per kg of textile waste diverted from dumping/burning
        final co2SavedKg = clothSavedKg * 3.6;

        // Pooled logistics save ~45% of route distance vs individual trips
        final pooledPickupCount = store.pickups
            .where((p) =>
                p.status != PickupStatus.rejected &&
                p.status != PickupStatus.cancelled)
            .length;
        final totalRouteKm = store.pickups
            .where((p) =>
                p.status != PickupStatus.rejected &&
                p.status != PickupStatus.cancelled)
            .fold<double>(0, (sum, p) => sum + p.distanceKm);
        final kmSaved =
            (totalRouteKm * 0.45) + (pooledPickupCount * 1.8) + (store.pools.length * 4.5);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                onPressed: () => _openEcommerceWebsite(context),
                style: FilledButton.styleFrom(
                  backgroundColor: ThreadLoopColors.forest900,
                  foregroundColor: ThreadLoopColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shopping_bag_outlined, size: 20),
                    SizedBox(width: 10),
                    Text(
                      'E-Commerce Website',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward, size: 20),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Circular Impact Saved',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: ThreadLoopColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: ThreadLoopColors.forest900,
                borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TOTAL CLOTH SAVED FROM DUMPING',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      letterSpacing: 1.0,
                      fontWeight: FontWeight.w700,
                      color: ThreadLoopColors.mint300,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${clothSavedKg.toStringAsFixed(1)} kg',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: ThreadLoopColors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Textile waste diverted from landfills and open burning into verified recycling.',
                    style: TextStyle(
                      fontSize: 12,
                      color: ThreadLoopColors.mist,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ImpactStatCard(
                    icon: Icons.eco_outlined,
                    label: 'CO₂ Saved',
                    value: '${co2SavedKg.toStringAsFixed(1)} kg',
                    caption: 'Emissions avoided',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ImpactStatCard(
                    icon: Icons.route_outlined,
                    label: 'Kilometres Saved',
                    value: '${kmSaved.toStringAsFixed(1)} km',
                    caption: 'Via pooled pickups',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Recycled Products in Store',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: ThreadLoopColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            if (store.recyclerProductsMade.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ThreadLoopColors.white,
                  borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                  border: Border.all(color: ThreadLoopColors.line),
                ),
                child: const Text(
                  'Recycled textile products will appear here once listed.',
                  style: TextStyle(color: ThreadLoopColors.muted),
                ),
              )
            else
              ...store.recyclerProductsMade.map(
                (prod) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ThreadLoopColors.white,
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                    border: Border.all(color: ThreadLoopColors.line),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: ThreadLoopColors.mint50,
                          borderRadius:
                              BorderRadius.circular(ThreadLoopRadii.sm),
                        ),
                        child: const Icon(
                          Icons.checkroom_outlined,
                          color: ThreadLoopColors.green700,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              prod.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: ThreadLoopColors.ink,
                              ),
                            ),
                            const Text(
                              'Made from recycled textile lots',
                              style: TextStyle(
                                fontSize: 12,
                                color: ThreadLoopColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusChip(
                        label: '₹${prod.priceInr}',
                        tone: StatusTone.ok,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ImpactStatCard extends StatelessWidget {
  const _ImpactStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
  });

  final IconData icon;
  final String label;
  final String value;
  final String caption;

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: ThreadLoopColors.green700),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: ThreadLoopColors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: ThreadLoopColors.forest900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            style: const TextStyle(
              fontSize: 11,
              color: ThreadLoopColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
