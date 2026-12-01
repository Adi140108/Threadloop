import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import '../../core/theme/app_theme.dart';
import '../../models/threadloop_models.dart';
import '../../services/threadloop_store.dart';
import '../../widgets/pickup_map.dart';

/// Admin pool creation: pick manufacturer pins on a map → review stats →
/// assign recycler + collector → create pool.
class PoolBuilderScreen extends StatefulWidget {
  const PoolBuilderScreen({super.key});

  @override
  State<PoolBuilderScreen> createState() => _PoolBuilderScreenState();
}

class _PoolBuilderScreenState extends State<PoolBuilderScreen> {
  final _store = ThreadLoopStore.instance;
  final _selectedIds = <String>{};
  int _step = 0; // 0 = map, 1 = review, 2 = assign

  RecyclerAccount? _recycler;
  CollectorAccount? _collector;
  final _productCtrl = TextEditingController();

  @override
  void dispose() {
    _productCtrl.dispose();
    super.dispose();
  }

  List<PickupItem> get _candidates => _store.poolablePickups;

  List<PickupItem> get _selected =>
      _candidates.where((p) => _selectedIds.contains(p.id)).toList();

  void _toggle(PickupItem p) {
    setState(() {
      if (!_selectedIds.remove(p.id)) _selectedIds.add(p.id);
    });
  }

  String _sortingLabel(PickupItem p) =>
      pickupIsSorted(p) ? p.category.label : 'Unsorted';

  String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    return '${d.inDays} d ago';
  }

  // ---------------------------------------------------------------- popup
  Future<void> _showPinPopup(PickupItem p) async {
    final isSelected = _selectedIds.contains(p.id);
    await showDialog<void>(
      context: context,
      builder: (dCtx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 40),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ThreadLoopRadii.md)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: pinColorForPickup(p),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      p.sellerName,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${p.id} · ${_ago(p.createdAt)}',
                style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: ThreadLoopColors.muted),
              ),
              const Divider(height: 18),
              _infoRow('Weight', '${p.declaredKg.toStringAsFixed(1)} kg'),
              _infoRow('Sorting', _sortingLabel(p)),
              _infoRow('Fabric', pickupMaterialLabel(p)),
              _infoRow('Rate', '₹${p.rateInr}/kg'),
              _infoRow('To pay', '₹${p.estInr}', strong: true),
              const SizedBox(height: 4),
              Text(
                p.address,
                style: const TextStyle(
                    fontSize: 12, color: ThreadLoopColors.muted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(dCtx).pop(),
                    child: const Text('Close'),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(dCtx).pop();
                      _toggle(p);
                    },
                    icon: Icon(
                        isSelected
                            ? Icons.remove_circle_outline
                            : Icons.add_circle_outline,
                        size: 18),
                    label: Text(isSelected ? 'Deselect' : 'Select pin'),
                    style: FilledButton.styleFrom(
                      backgroundColor: isSelected
                          ? ThreadLoopColors.problemText
                          : kPinSelectedGreen,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String k, String v, {bool strong = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(k,
                style: const TextStyle(
                    fontSize: 13, color: ThreadLoopColors.muted)),
          ),
          Expanded(
            child: Text(
              v,
              style: TextStyle(
                fontSize: strong ? 16 : 13,
                fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                color:
                    strong ? ThreadLoopColors.green700 : ThreadLoopColors.ink,
                fontFamily: strong ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- step 0
  Widget _buildMapStep() {
    final candidates = _candidates;
    final located = candidates.where((p) => pickupLatLng(p) != null).toList();
    final missing = candidates.length - located.length;
    final points = located.map((p) => pickupLatLng(p)!).toList();

    final MapOptions options;
    if (points.length >= 2) {
      options = MapOptions(
        initialCameraFit: CameraFit.coordinates(
          coordinates: points,
          padding: const EdgeInsets.fromLTRB(40, 120, 40, 260),
          maxZoom: 15,
        ),
      );
    } else {
      options = MapOptions(
        initialCenter: points.isNotEmpty ? points.first : kTiruppurCenter,
        initialZoom: 13.5,
      );
    }

    final selected = _selected;
    final totals = materialTotals(selected);
    final totalKg = selected.fold<double>(0, (s, p) => s + p.declaredKg);
    final totalInr = selected.fold<int>(0, (s, p) => s + p.estInr);

    return Stack(
      children: [
        FlutterMap(
          options: options,
          children: [
            threadLoopTileLayer(),
            MarkerLayer(
              markers: located.map((p) {
                final sel = _selectedIds.contains(p.id);
                return pinMarker(
                  point: pickupLatLng(p)!,
                  size: sel ? 46 : 40,
                  pin: MapPin(
                    color: sel ? kPinSelectedGreen : pinColorForPickup(p),
                    selected: sel,
                    size: sel ? 46 : 40,
                  ),
                  onTap: () => _showPinPopup(p),
                );
              }).toList(),
            ),
            threadLoopAttribution(),
          ],
        ),
        Positioned(
          top: 12,
          left: 12,
          child: MapLegend(entries: materialLegendEntries()),
        ),
        Positioned(
          top: 12,
          right: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: ThreadLoopColors.forest900,
              borderRadius: BorderRadius.circular(ThreadLoopRadii.pill),
            ),
            child: Text(
              '${located.length} pins${missing > 0 ? ' · $missing no GPS' : ''}',
              style: const TextStyle(
                color: ThreadLoopColors.mint300,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
        if (located.isEmpty)
          Center(
            child: Container(
              margin: const EdgeInsets.all(32),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ThreadLoopColors.white,
                borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
              ),
              child: const Text(
                'No booked pickups with a location yet. Pins appear here when manufacturers book a pickup.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        // Selection summary panel
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: const BoxDecoration(
              color: ThreadLoopColors.white,
              borderRadius: BorderRadius.vertical(
                  top: Radius.circular(ThreadLoopRadii.lg)),
              boxShadow: [
                BoxShadow(color: Color(0x22000000), blurRadius: 12),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _stat('PINS', '${selected.length}'),
                      _stat('WEIGHT', '${totalKg.toStringAsFixed(1)} kg'),
                      _stat('TO PAY', '₹$totalInr'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (totals.isEmpty)
                    const Text(
                      'Tap a pin to see details and select it for this pool.',
                      style: TextStyle(
                          fontSize: 12, color: ThreadLoopColors.muted),
                    )
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: totals.map((t) => _materialChip(t)).toList(),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (selected.isNotEmpty)
                        TextButton(
                          onPressed: () => setState(() => _selectedIds.clear()),
                          child: const Text('Clear'),
                        ),
                      const Spacer(),
                      SizedBox(
                        height: 46,
                        child: FilledButton.icon(
                          onPressed: selected.isEmpty
                              ? null
                              : () => setState(() => _step = 1),
                          icon: const Icon(Icons.arrow_forward),
                          label: const Text('Next'),
                          style: FilledButton.styleFrom(
                            backgroundColor: ThreadLoopColors.green700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stat(String label, String value) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 10,
                    color: ThreadLoopColors.muted,
                    fontWeight: FontWeight.w700)),
            Text(value,
                style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: ThreadLoopColors.forest900)),
          ],
        ),
      );

  Widget _materialChip(MaterialTotal t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: t.color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(ThreadLoopRadii.pill),
          border: Border.all(color: t.color.withOpacity(0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: t.color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Text(
              '${t.label} · ${t.kg.toStringAsFixed(0)} kg',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );

  // ---------------------------------------------------------------- step 1
  Widget _buildReviewStep() {
    final selected = _selected;
    final totals = materialTotals(selected);
    final totalKg = selected.fold<double>(0, (s, p) => s + p.declaredKg);
    final totalInr = selected.fold<int>(0, (s, p) => s + p.estInr);

    return Column(
      children: [
        Expanded(
          child: ListView(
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
                    _darkStat('PICKUPS', '${selected.length}'),
                    _darkStat(
                        'FINAL WEIGHT', '${totalKg.toStringAsFixed(1)} kg'),
                    _darkStat('TOTAL PAY', '₹$totalInr'),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text('By fabric type',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: ThreadLoopColors.white,
                  borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                  border: Border.all(color: ThreadLoopColors.line),
                ),
                child: Column(
                  children: [
                    for (final t in totals)
                      ListTile(
                        dense: true,
                        leading:
                            CircleAvatar(radius: 7, backgroundColor: t.color),
                        title: Text(t.label,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle:
                            Text('${t.count} pickup${t.count == 1 ? '' : 's'}'),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${t.kg.toStringAsFixed(1)} kg',
                                style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w700)),
                            Text('₹${t.amountInr}',
                                style: const TextStyle(
                                    fontFamily: 'monospace',
                                    color: ThreadLoopColors.green700,
                                    fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    const Divider(height: 1),
                    ListTile(
                      dense: true,
                      title: const Text('Total',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                      trailing: Text(
                        '${totalKg.toStringAsFixed(1)} kg · ₹$totalInr',
                        style: const TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w800,
                            color: ThreadLoopColors.forest900),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text('Pickups in this pool',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...selected.map((p) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ThreadLoopColors.white,
                      borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                      border: Border.all(color: ThreadLoopColors.line),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                            radius: 6, backgroundColor: pinColorForPickup(p)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.sellerName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              Text(
                                '${pickupMaterialLabel(p)} · ${_sortingLabel(p)}',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: ThreadLoopColors.muted),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${p.declaredKg.toStringAsFixed(1)} kg',
                                style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w700)),
                            Text('₹${p.estInr}',
                                style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 12,
                                    color: ThreadLoopColors.green700)),
                          ],
                        ),
                        IconButton(
                          tooltip: 'Remove',
                          icon: const Icon(Icons.close,
                              size: 18, color: ThreadLoopColors.muted),
                          onPressed: () {
                            setState(() => _selectedIds.remove(p.id));
                            if (_selectedIds.isEmpty) {
                              setState(() => _step = 0);
                            }
                          },
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        ),
        _bottomBar(
          back: () => setState(() => _step = 0),
          nextLabel: 'Confirm & Next',
          onNext: () {
            _recycler ??=
                _store.recyclers.isNotEmpty ? _store.recyclers.first : null;
            _collector ??=
                _store.collectors.isNotEmpty ? _store.collectors.first : null;
            if (_productCtrl.text.isEmpty) {
              _productCtrl.text = _recycler?.products.isNotEmpty == true
                  ? _recycler!.products.first
                  : 'Recycled Cotton Yarn';
            }
            setState(() => _step = 2);
          },
        ),
      ],
    );
  }

  Widget _darkStat(String label, String value) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: ThreadLoopColors.mist, fontSize: 10)),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(
                    fontFamily: 'monospace',
                    color: ThreadLoopColors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      );

  // ---------------------------------------------------------------- step 2
  Widget _buildAssignStep() {
    final recyclers = _store.recyclers;
    final collectors = _store.collectors;
    final selected = _selected;
    final totalKg = selected.fold<double>(0, (s, p) => s + p.declaredKg);
    final totalInr = selected.fold<int>(0, (s, p) => s + p.estInr);
    final canCreate = _recycler != null &&
        _collector != null &&
        _productCtrl.text.trim().isNotEmpty;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '${selected.length} pickups · ${totalKg.toStringAsFixed(1)} kg · ₹$totalInr',
                style: const TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                    color: ThreadLoopColors.forest900),
              ),
              const SizedBox(height: 16),
              const Text('Give waste to recycler',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              if (recyclers.isEmpty)
                const _EmptyNote('No recyclers registered yet.'),
              ...recyclers.map((r) => _choiceCard(
                    selected: _recycler?.id == r.id,
                    icon: Icons.factory_outlined,
                    title: r.name,
                    subtitle: [
                      r.address,
                      if (r.products.isNotEmpty) r.products.join(', ')
                    ].where((e) => e.isNotEmpty).join('\n'),
                    onTap: () => setState(() {
                      _recycler = r;
                      if (r.products.isNotEmpty) {
                        _productCtrl.text = r.products.first;
                      }
                    }),
                  )),
              const SizedBox(height: 16),
              const Text('Collector who will collect',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              if (collectors.isEmpty)
                const _EmptyNote(
                    'No collectors yet — create one in Rates & Docs.'),
              ...collectors.map((c) => _choiceCard(
                    selected: _collector?.id == c.id,
                    icon: Icons.local_shipping_outlined,
                    title: c.name,
                    subtitle: [c.phone, c.email]
                        .where((e) => e.isNotEmpty)
                        .join(' · '),
                    onTap: () => setState(() => _collector = c),
                  )),
              const SizedBox(height: 16),
              const Text('Item to be made',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              if (_recycler?.products.isNotEmpty == true)
                Wrap(
                  spacing: 6,
                  children: _recycler!.products
                      .map((prod) => ChoiceChip(
                            label: Text(prod),
                            selected: _productCtrl.text == prod,
                            onSelected: (_) =>
                                setState(() => _productCtrl.text = prod),
                          ))
                      .toList(),
                ),
              const SizedBox(height: 6),
              TextField(
                controller: _productCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Item made (auto-selected in Batches)',
                  filled: true,
                  fillColor: ThreadLoopColors.white,
                ),
              ),
            ],
          ),
        ),
        _bottomBar(
          back: () => setState(() => _step = 1),
          nextLabel: 'Create Pool',
          nextIcon: Icons.check,
          onNext: canCreate ? _createPool : null,
        ),
      ],
    );
  }

  Widget _choiceCard({
    required bool selected,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? ThreadLoopColors.mint50 : ThreadLoopColors.white,
            borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
            border: Border.all(
              color:
                  selected ? ThreadLoopColors.green700 : ThreadLoopColors.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: ThreadLoopColors.green700),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (subtitle.isNotEmpty)
                      Text(subtitle,
                          style: const TextStyle(
                              fontSize: 12, color: ThreadLoopColors.muted)),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected
                    ? ThreadLoopColors.green700
                    : ThreadLoopColors.lineStrong,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomBar({
    required VoidCallback back,
    required String nextLabel,
    required VoidCallback? onNext,
    IconData nextIcon = Icons.arrow_forward,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: ThreadLoopColors.white,
        border: Border(top: BorderSide(color: ThreadLoopColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            OutlinedButton.icon(
              onPressed: back,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back'),
            ),
            const Spacer(),
            SizedBox(
              height: 46,
              child: FilledButton.icon(
                onPressed: onNext,
                icon: Icon(nextIcon),
                label: Text(nextLabel),
                style: FilledButton.styleFrom(
                    backgroundColor: ThreadLoopColors.green700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _createPool() {
    final pool = _store.createPoolFromPickups(
      selected: _selected,
      recycler: _recycler!,
      collector: _collector!,
      targetProduct: _productCtrl.text,
    );
    Navigator.of(context).pop(pool);
  }

  @override
  Widget build(BuildContext context) {
    const titles = [
      'Select pickups on map',
      'Review pool stats',
      'Assign recycler & collector',
    ];
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step -= 1);
      },
      child: AnimatedBuilder(
        animation: _store,
        builder: (context, _) => Scaffold(
          backgroundColor: ThreadLoopColors.paper,
          appBar: AppBar(
            backgroundColor: ThreadLoopColors.forest900,
            foregroundColor: ThreadLoopColors.white,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Create Pool',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text('Step ${_step + 1} of 3 · ${titles[_step]}',
                    style: const TextStyle(
                        fontSize: 12, color: ThreadLoopColors.mist)),
              ],
            ),
          ),
          body: switch (_step) {
            0 => _buildMapStep(),
            1 => _buildReviewStep(),
            _ => _buildAssignStep(),
          },
        ),
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: ThreadLoopColors.attentionBg,
          borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
        ),
        child: Text(text,
            style: const TextStyle(
                color: ThreadLoopColors.attentionText, fontSize: 13)),
      );
}

/// Small read-only map preview centred on the most recently booked pin.
class AdminPinsPreviewMap extends StatelessWidget {
  const AdminPinsPreviewMap({super.key, required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    final pins = store.poolablePickups
        .where((p) => pickupLatLng(p) != null)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final latest = pins.isNotEmpty ? pins.first : null;
    final center = latest != null ? pickupLatLng(latest)! : kTiruppurCenter;

    return ClipRRect(
      borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
      child: SizedBox(
        height: 190,
        child: Stack(
          children: [
            FlutterMap(
              // Key forces re-centre when the latest pin changes.
              key: ValueKey('preview-${latest?.id}'),
              options: MapOptions(
                initialCenter: center,
                initialZoom: 14,
                interactionOptions:
                    const InteractionOptions(flags: InteractiveFlag.none),
                onTap: (_, __) => onOpen(),
              ),
              children: [
                threadLoopTileLayer(),
                MarkerLayer(
                  markers: pins
                      .map((p) => pinMarker(
                            point: pickupLatLng(p)!,
                            size: p == latest ? 40 : 30,
                            pin: MapPin(
                              color: pinColorForPickup(p),
                              size: p == latest ? 40 : 30,
                            ),
                            onTap: onOpen,
                          ))
                      .toList(),
                ),
                threadLoopAttribution(),
              ],
            ),
            Positioned(
              left: 10,
              right: 10,
              top: 10,
              child: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: ThreadLoopColors.forest900,
                      borderRadius: BorderRadius.circular(ThreadLoopRadii.pill),
                    ),
                    child: Text(
                      '${pins.length} pickups awaiting pool',
                      style: const TextStyle(
                        color: ThreadLoopColors.mint300,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Material(
                    color: ThreadLoopColors.white,
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Open map',
                      icon: const Icon(Icons.open_in_full,
                          size: 18, color: ThreadLoopColors.forest900),
                      onPressed: onOpen,
                    ),
                  ),
                ],
              ),
            ),
            if (latest != null)
              Positioned(
                left: 10,
                bottom: 10,
                right: 70,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: ThreadLoopColors.white.withOpacity(0.95),
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                  ),
                  child: Text(
                    'Latest: ${latest.sellerName} · ${latest.declaredKg.toStringAsFixed(0)} kg ${pickupMaterialLabel(latest)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
