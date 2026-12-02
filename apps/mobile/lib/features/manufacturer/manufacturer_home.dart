import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../models/threadloop_models.dart';
import '../../services/threadloop_store.dart';
import '../../widgets/design_components.dart';

class ManufacturerHomeScreen extends StatefulWidget {
  const ManufacturerHomeScreen({super.key});

  @override
  State<ManufacturerHomeScreen> createState() => _ManufacturerHomeScreenState();
}

class _ManufacturerHomeScreenState extends State<ManufacturerHomeScreen> {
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
                  store.isDemoMode
                      ? 'Manufacturer · Demo Mode'
                      : 'Manufacturer',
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
              _MyPickupsTab(onNewPickup: () => setState(() => _tabIndex = 1)),
              _SellWasteTab(onBooked: () => setState(() => _tabIndex = 0)),
              const _ProfileTab(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            backgroundColor: ThreadLoopColors.white,
            indicatorColor: ThreadLoopColors.mint100,
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon:
                    Icon(Icons.inventory_2, color: ThreadLoopColors.green700),
                label: 'My Pickups',
              ),
              NavigationDestination(
                icon: Icon(Icons.add_circle_outline),
                selectedIcon:
                    Icon(Icons.add_circle, color: ThreadLoopColors.green700),
                label: 'Sell Waste',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon:
                    Icon(Icons.person, color: ThreadLoopColors.green700),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MyPickupsTab extends StatelessWidget {
  const _MyPickupsTab({required this.onNewPickup});
  final VoidCallback onNewPickup;

  StatusTone _toneFor(PickupStatus status) => switch (status) {
        PickupStatus.booked => StatusTone.idle,
        PickupStatus.pooled => StatusTone.progress,
        PickupStatus.dispatched => StatusTone.ok,
        PickupStatus.collected => StatusTone.ok,
        PickupStatus.rejected => StatusTone.problem,
        PickupStatus.cancelled => StatusTone.idle,
      };

  @override
  Widget build(BuildContext context) {
    final pickups = ThreadLoopStore.instance.pickups;
    final activePickups = pickups
        .where((p) =>
            p.status != PickupStatus.rejected &&
            p.status != PickupStatus.cancelled)
        .toList();
    final totalKg = activePickups.fold<double>(
        0, (sum, p) => sum + (p.verifiedKg ?? p.declaredKg));
    final totalInr =
        activePickups.fold<int>(0, (sum, p) => sum + (p.finalInr ?? p.estInr));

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
                    const Text('TOTAL WASTE LOGGED',
                        style: TextStyle(
                            color: ThreadLoopColors.mist,
                            fontSize: 11,
                            letterSpacing: 0.5)),
                    const SizedBox(height: 4),
                    Text(
                      '${totalKg.toStringAsFixed(1)} kg',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        color: ThreadLoopColors.white,
                        fontSize: 24,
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
                    const Text('EST. / EARNED VALUE',
                        style: TextStyle(
                            color: ThreadLoopColors.mist,
                            fontSize: 11,
                            letterSpacing: 0.5)),
                    const SizedBox(height: 4),
                    Text(
                      '₹$totalInr',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        color: ThreadLoopColors.mint300,
                        fontSize: 24,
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
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Pickups',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: ThreadLoopColors.ink,
              ),
            ),
            TextButton.icon(
              onPressed: onNewPickup,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Book pickup'),
              style: TextButton.styleFrom(
                foregroundColor: ThreadLoopColors.green700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (pickups.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: ThreadLoopColors.white,
              borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
              border: Border.all(color: ThreadLoopColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'No pickups booked yet',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Tap "Book pickup" to weigh and list your first waste lot.',
                  style: TextStyle(color: ThreadLoopColors.muted, fontSize: 14),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: onNewPickup,
                  style: FilledButton.styleFrom(
                      backgroundColor: ThreadLoopColors.green700),
                  child: const Text('Sell waste'),
                ),
              ],
            ),
          )
        else
          ...pickups.map((p) {
            final displayKg = p.verifiedKg ?? p.declaredKg;
            final displayInr = p.finalInr ?? p.estInr;
            final canEdit = p.status == PickupStatus.booked;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: ThreadLoopColors.white,
                borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                border: Border.all(color: ThreadLoopColors.line),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                onTap: () => _showPickupDetails(context, p),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            p.id,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusChip(
                            label: p.status.label,
                            tone: _toneFor(p.status),
                          ),
                          const Spacer(),
                          if (canEdit)
                            IconButton(
                              tooltip: 'Edit pickup',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _openEditSheet(context, p),
                              icon: const Icon(Icons.edit_outlined,
                                  size: 20, color: ThreadLoopColors.green700),
                            ),
                          const Icon(Icons.qr_code_2,
                              color: ThreadLoopColors.green700, size: 26),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          FabricChip(fabric: p.fabric),
                          if (p.customFabricName != null) ...[
                            const SizedBox(width: 6),
                            Text(
                              '(${p.customFabricName})',
                              style: const TextStyle(
                                color: ThreadLoopColors.muted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                          const SizedBox(width: 8),
                          Text(
                            '${displayKg.toStringAsFixed(1)} kg · ₹$displayInr',
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w600,
                              color: ThreadLoopColors.ink,
                            ),
                          ),
                        ],
                      ),
                      if (p.status == PickupStatus.rejected &&
                          (p.verificationNote ?? '').isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Reason: ${p.verificationNote}',
                          style: const TextStyle(
                            color: ThreadLoopColors.problemText,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      if (p.status == PickupStatus.pooled ||
                          p.status == PickupStatus.dispatched ||
                          p.status == PickupStatus.collected) ...[
                        const SizedBox(height: 10),
                        _CollectorContactBar(
                          name: p.collectorName ?? 'Karthik M.',
                          phone: p.collectorPhone ?? '+91 98422 11408',
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  void _openEditSheet(BuildContext context, PickupItem p) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ThreadLoopColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(ThreadLoopRadii.lg)),
      ),
      builder: (_) => _EditPickupSheet(pickup: p),
    );
  }

  void _showPickupDetails(BuildContext context, PickupItem p) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ThreadLoopColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(ThreadLoopRadii.lg)),
      ),
      builder: (sheetCtx) {
        final canCancel =
            p.status == PickupStatus.booked || p.status == PickupStatus.pooled;
        final canEdit = p.status == PickupStatus.booked;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Pickup ${p.id}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    StatusChip(label: p.status.label, tone: _toneFor(p.status)),
                  ],
                ),
                const SizedBox(height: 14),
                if (p.status == PickupStatus.dispatched ||
                    p.status == PickupStatus.collected)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: ThreadLoopColors.white,
                        borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                        border: Border.all(color: ThreadLoopColors.line),
                      ),
                      child: Column(
                        children: [
                          QrImageView(
                            data: p.qrToken,
                            version: QrVersions.auto,
                            size: 168,
                            backgroundColor: ThreadLoopColors.white,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            p.qrToken,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                              color: ThreadLoopColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: ThreadLoopColors.mint50,
                      borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                      border: Border.all(color: ThreadLoopColors.mint100),
                    ),
                    child: Text(
                      p.status == PickupStatus.booked
                          ? 'QR will appear after Admin assigns this pickup to a pool and the Recycler accepts it.'
                          : p.status == PickupStatus.pooled
                              ? 'Pooled · Waiting for Recycler to accept the pool before generating your pickup QR.'
                              : 'Pickup QR is not active (${p.status.label}).',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: ThreadLoopColors.green700,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
                WeighSlipCard(
                  idLabel: p.id,
                  kg: p.verifiedKg ?? p.declaredKg,
                  rateInr: p.verifiedCategory?.rateInrPerKg ?? p.rateInr,
                  totalInr: p.finalInr ?? p.estInr,
                  categoryLabel: p.customFabricName != null
                      ? '${(p.verifiedCategory ?? p.category).label} (${p.customFabricName})'
                      : (p.verifiedCategory ?? p.category).label,
                  isVerified: p.verifiedKg != null,
                  note: p.address,
                ),
                if (canEdit || canCancel) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      if (canEdit)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(sheetCtx).pop();
                              _openEditSheet(context, p);
                            },
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Edit'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                          ),
                        ),
                      if (canEdit && canCancel) const SizedBox(width: 10),
                      if (canCancel)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              ThreadLoopStore.instance.cancelPickup(p);
                              Navigator.of(sheetCtx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text('Pickup ${p.id} cancelled')),
                              );
                            },
                            icon: const Icon(Icons.cancel_outlined, size: 18),
                            label: const Text('Cancel Pickup'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: ThreadLoopColors.problemText,
                              side: const BorderSide(
                                  color: ThreadLoopColors.problemText),
                              minimumSize: const Size.fromHeight(48),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EditPickupSheet extends StatefulWidget {
  const _EditPickupSheet({required this.pickup});
  final PickupItem pickup;

  @override
  State<_EditPickupSheet> createState() => _EditPickupSheetState();
}

class _EditPickupSheetState extends State<_EditPickupSheet> {
  late bool _aiSorted;
  late FabricType _fabric;
  late double _kg;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _customFabricCtrl;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _aiSorted = widget.pickup.aiSorted;
    _fabric = widget.pickup.fabric;
    _kg = widget.pickup.declaredKg;
    _addressCtrl = TextEditingController(text: widget.pickup.address);
    _customFabricCtrl =
        TextEditingController(text: widget.pickup.customFabricName ?? '');
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _customFabricCtrl.dispose();
    super.dispose();
  }

  Future<void> _autoLocate() async {
    setState(() => _locating = true);
    final res = await _resolveCurrentAddress();
    if (!mounted) return;
    setState(() => _locating = false);
    if (res.address != null) {
      _addressCtrl.text = res.address!;
    } else if (res.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(res.error!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveFabric = _aiSorted ? _fabric : FabricType.other;
    final category = computeWasteCategory(
      isSorted: _aiSorted,
      aiConfidence: 0.90,
      fabric: effectiveFabric,
    );
    final estInr = (_kg * category.rateInrPerKg).round();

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
            Text('Edit ${widget.pickup.id}',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Sorted'),
                    selected: _aiSorted,
                    selectedColor: ThreadLoopColors.mint100,
                    onSelected: (_) => setState(() => _aiSorted = true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Mixed'),
                    selected: !_aiSorted,
                    selectedColor: ThreadLoopColors.attentionBg,
                    onSelected: (_) => setState(() => _aiSorted = false),
                  ),
                ),
              ],
            ),
            if (_aiSorted) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: FabricType.values
                    .map((f) => FabricChip(
                          fabric: f,
                          selected: _fabric == f,
                          onTap: () => setState(() => _fabric = f),
                        ))
                    .toList(),
              ),
              if (_fabric == FabricType.other) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _customFabricCtrl,
                  decoration: InputDecoration(
                    labelText: 'Enter fabric type manually',
                    filled: true,
                    fillColor: ThreadLoopColors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                    ),
                  ),
                ),
              ],
            ],
            const SizedBox(height: 12),
            KgStepper(
              value: _kg,
              onChanged: (v) => setState(() => _kg = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _addressCtrl,
              decoration: InputDecoration(
                labelText: 'Pickup address',
                filled: true,
                fillColor: ThreadLoopColors.white,
                suffixIcon: IconButton(
                  tooltip: 'Use current location',
                  onPressed: _locating ? null : _autoLocate,
                  icon: _locating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location,
                          color: ThreadLoopColors.green700),
                ),
              ),
            ),
            const SizedBox(height: 12),
            WeighSlipCard(
              idLabel: widget.pickup.id,
              kg: _kg,
              rateInr: category.rateInrPerKg,
              totalInr: estInr,
              categoryLabel: category.label,
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: () {
                  ThreadLoopStore.instance.updatePickup(
                    pickup: widget.pickup,
                    fabric: effectiveFabric,
                    declaredKg: _kg,
                    aiSorted: _aiSorted,
                    address: _addressCtrl.text.trim(),
                    customFabricName: _customFabricCtrl.text.trim(),
                  );
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Updated ${widget.pickup.id}')),
                  );
                },
                style: FilledButton.styleFrom(
                    backgroundColor: ThreadLoopColors.green700),
                child: const Text('Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SellWasteTab extends StatefulWidget {
  const _SellWasteTab({required this.onBooked});
  final VoidCallback onBooked;

  @override
  State<_SellWasteTab> createState() => _SellWasteTabState();
}

class _SellWasteTabState extends State<_SellWasteTab> {
  FabricType _fabric = FabricType.cotton;
  double _kg = 40.0;
  bool _aiSorted = true;
  bool _locating = false;
  double? _lat;
  double? _lng;
  late final TextEditingController _addressController;
  final _customFabricController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final savedAddr = ThreadLoopStore.instance.userAddress;
    _addressController = TextEditingController(
      text: savedAddr.isNotEmpty
          ? savedAddr
          : '14, T.N.K Puram Main Rd, Tiruppur',
    );
  }

  @override
  void dispose() {
    _addressController.dispose();
    _customFabricController.dispose();
    super.dispose();
  }

  Future<void> _autoLocate() async {
    setState(() => _locating = true);
    final res = await _resolveCurrentAddress();
    if (!mounted) return;
    setState(() => _locating = false);
    if (res.address != null) {
      _addressController.text = res.address!;
      _lat = res.lat;
      _lng = res.lng;
    } else if (res.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(res.error!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveFabric = _aiSorted ? _fabric : FabricType.other;
    final category = computeWasteCategory(
      isSorted: _aiSorted,
      aiConfidence: 0.90,
      fabric: effectiveFabric,
    );
    final estInr = (_kg * category.rateInrPerKg).round();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          '1. Select lot type',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ThreadLoopColors.white,
            borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
            border: Border.all(color: ThreadLoopColors.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Text('Sorted'),
                  selected: _aiSorted,
                  selectedColor: ThreadLoopColors.mint100,
                  onSelected: (_) => setState(() => _aiSorted = true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: const Text('Mixed'),
                  selected: !_aiSorted,
                  selectedColor: ThreadLoopColors.attentionBg,
                  onSelected: (_) => setState(() => _aiSorted = false),
                ),
              ),
            ],
          ),
        ),
        if (_aiSorted) ...[
          const SizedBox(height: 16),
          const Text(
            '2. Select fabric type',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: FabricType.values.map((f) {
              return FabricChip(
                fabric: f,
                selected: _fabric == f,
                onTap: () => setState(() => _fabric = f),
              );
            }).toList(),
          ),
          if (_fabric == FabricType.other) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _customFabricController,
              decoration: InputDecoration(
                labelText: 'Write fabric type manually (e.g. Denim, Linen)',
                filled: true,
                fillColor: ThreadLoopColors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                ),
              ),
            ),
          ],
        ],
        const SizedBox(height: 16),
        Text(
          _aiSorted ? '3. Estimated weight' : '2. Estimated weight',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        KgStepper(
          value: _kg,
          onChanged: (v) => setState(() => _kg = v),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _addressController,
          decoration: InputDecoration(
            labelText: 'Pickup address',
            filled: true,
            fillColor: ThreadLoopColors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
            ),
            suffixIcon: IconButton(
              tooltip: 'Use current address',
              onPressed: _locating ? null : _autoLocate,
              icon: _locating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location,
                      color: ThreadLoopColors.green700),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _locating ? null : _autoLocate,
            icon: const Icon(Icons.gps_fixed, size: 16),
            label: Text(_locating
                ? 'Locating current address...'
                : 'Use current location (GPS)'),
            style: TextButton.styleFrom(
              foregroundColor: ThreadLoopColors.green700,
              padding: EdgeInsets.zero,
            ),
          ),
        ),
        const SizedBox(height: 10),
        WeighSlipCard(
          idLabel: 'NEW PICKUP',
          kg: _kg,
          rateInr: category.rateInrPerKg,
          totalInr: estInr,
          categoryLabel: (_aiSorted &&
                  _fabric == FabricType.other &&
                  _customFabricController.text.trim().isNotEmpty)
              ? '${category.label} (${_customFabricController.text.trim()})'
              : category.label,
          note:
              'Rate ₹${category.rateInrPerKg}/kg locks at booking. Mixed waste is paid at ₹22/kg.',
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton(
            onPressed: () => _showBookingSummaryDialog(
              context,
              effectiveFabric: effectiveFabric,
              category: category,
              estInr: estInr,
            ),
            style: FilledButton.styleFrom(
              backgroundColor: ThreadLoopColors.green700,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
              ),
            ),
            child: const Text(
              'Book Pickup',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  void _showBookingSummaryDialog(
    BuildContext context, {
    required FabricType effectiveFabric,
    required WasteCategory category,
    required int estInr,
  }) {
    final address = _addressController.text.trim();
    final customFabric = _customFabricController.text.trim();
    final fabricDisplay =
        (_fabric == FabricType.other && customFabric.isNotEmpty)
            ? 'Others ($customFabric)'
            : effectiveFabric.label;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: ThreadLoopColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
          ),
          title: const Text(
            'Confirm pickup summary',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _summaryRow('Lot type', _aiSorted ? 'Sorted' : 'Mixed'),
              if (_aiSorted) _summaryRow('Fabric type', fabricDisplay),
              _summaryRow('Weight', '${_kg.toStringAsFixed(1)} kg'),
              _summaryRow('Rate', '₹${category.rateInrPerKg}/kg'),
              _summaryRow(
                  'Address', address.isEmpty ? 'Not provided' : address),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Estimated payout',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ThreadLoopColors.ink,
                    ),
                  ),
                  Text(
                    '₹$estInr',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: ThreadLoopColors.green700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Back'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.of(dialogCtx).pop();
                // Drop the manufacturer's current location pin for the
                // admin pooling map if it wasn't captured via auto-locate.
                if (_lat == null || _lng == null) {
                  final loc = await _resolveCurrentAddress();
                  if (!mounted) return;
                  if (loc.lat != null && loc.lng != null) {
                    _lat = loc.lat;
                    _lng = loc.lng;
                  } else if (loc.error != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(
                            '${loc.error} Pickup booked without a map pin.')));
                  }
                }
                final booked = ThreadLoopStore.instance.bookPickup(
                  fabric: effectiveFabric,
                  declaredKg: _kg,
                  aiSorted: _aiSorted,
                  aiConfidence: 0.90,
                  aiReason: _aiSorted ? 'Sorted lot' : 'Mixed lot',
                  address: address,
                  customFabricName: (_aiSorted &&
                          effectiveFabric == FabricType.other &&
                          customFabric.isNotEmpty)
                      ? customFabric
                      : null,
                  lat: _lat,
                  lng: _lng,
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'Booked ${booked.id} · Waiting for Recycler pool acceptance'),
                    backgroundColor: ThreadLoopColors.forest900,
                  ),
                );
                widget.onBooked();
              },
              style: FilledButton.styleFrom(
                backgroundColor: ThreadLoopColors.green700,
              ),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                color: ThreadLoopColors.muted,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: ThreadLoopColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CollectorContactBar extends StatelessWidget {
  const _CollectorContactBar({
    required this.name,
    required this.phone,
  });

  final String name;
  final String phone;

  Future<void> _callCollector(BuildContext context) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri(scheme: 'tel', path: cleaned);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open dialer for $phone')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: ThreadLoopColors.progressBg,
        borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
      ),
      child: Row(
        children: [
          const Icon(Icons.person_outline,
              size: 16, color: ThreadLoopColors.progressText),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Collector: $name',
                  style: const TextStyle(
                    color: ThreadLoopColors.progressText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  phone,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    color: ThreadLoopColors.progressText,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: () => _callCollector(context),
            icon: const Icon(Icons.call, size: 15),
            label: const Text('Call'),
            style: FilledButton.styleFrom(
              backgroundColor: ThreadLoopColors.green700,
              foregroundColor: ThreadLoopColors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 34),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTab extends StatefulWidget {
  const _ProfileTab();

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _orgCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _bankAccountCtrl;
  late final TextEditingController _ifscCtrl;
  late String _priorDisposal;
  bool _saving = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    final store = ThreadLoopStore.instance;
    _nameCtrl = TextEditingController(text: store.userName);
    _phoneCtrl = TextEditingController(text: store.userPhone);
    _orgCtrl = TextEditingController(text: store.userOrg);
    _addressCtrl = TextEditingController(text: store.userAddress);
    _bankAccountCtrl = TextEditingController(text: store.userBankAccount);
    _ifscCtrl = TextEditingController(text: store.userIfscCode);
    _priorDisposal = store.userPriorDisposal;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _orgCtrl.dispose();
    _addressCtrl.dispose();
    _bankAccountCtrl.dispose();
    _ifscCtrl.dispose();
    super.dispose();
  }

  Future<void> _autoLocate() async {
    setState(() => _locating = true);
    final res = await _resolveCurrentAddress();
    if (!mounted) return;
    setState(() => _locating = false);
    if (res.address != null) {
      _addressCtrl.text = res.address!;
    } else if (res.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(res.error!)));
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await ThreadLoopStore.instance.updateManufacturerProfile(
      name: _nameCtrl.text,
      phone: _phoneCtrl.text,
      orgName: _orgCtrl.text,
      address: _addressCtrl.text,
      priorDisposal: _priorDisposal,
      bankAccount: _bankAccountCtrl.text,
      ifscCode: _ifscCtrl.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile updated'),
        backgroundColor: ThreadLoopColors.forest900,
      ),
    );
  }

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
              const CircleAvatar(
                radius: 24,
                backgroundColor: ThreadLoopColors.forest800,
                child: Icon(Icons.factory_outlined,
                    color: ThreadLoopColors.mint300),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.userOrg,
                      style: const TextStyle(
                        color: ThreadLoopColors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (store.userEmail.isNotEmpty)
                      Text(
                        store.userEmail,
                        style: const TextStyle(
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
              const Text(
                'Unit & Contact Details',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Full name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _orgCtrl,
                decoration: InputDecoration(
                  labelText: 'Garment unit / factory name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Phone number',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _addressCtrl,
                decoration: InputDecoration(
                  labelText: 'Factory address',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                  ),
                  suffixIcon: IconButton(
                    tooltip: 'Use current location',
                    onPressed: _locating ? null : _autoLocate,
                    icon: _locating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location,
                            color: ThreadLoopColors.green700),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _priorDisposal,
                decoration: InputDecoration(
                  labelText: 'Prior waste disposal',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                  ),
                ),
                items: const [
                  DropdownMenuItem(value: 'burnt', child: Text('Burnt')),
                  DropdownMenuItem(
                      value: 'dumped', child: Text('Dumped with garbage')),
                  DropdownMenuItem(
                      value: 'given_free', child: Text('Given away free')),
                  DropdownMenuItem(
                      value: 'scrap_trader',
                      child: Text('Sold to scrap trader')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _priorDisposal = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _bankAccountCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Bank Account Number',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _ifscCtrl,
                decoration: InputDecoration(
                  labelText: 'IFSC Code',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: ThreadLoopColors.green700,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                    ),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: ThreadLoopColors.white,
                          ),
                        )
                      : const Text(
                          'Save Profile',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<({String? address, double? lat, double? lng, String? error})>
    _resolveCurrentAddress() async {
  try {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return (
        address: null,
        lat: null,
        lng: null,
        error: 'Location services are disabled on this phone.'
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return (
        address: null,
        lat: null,
        lng: null,
        error: 'Location permission denied.'
      );
    }

    final pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: const Duration(seconds: 10),
    );

    try {
      final placemarks =
          await placemarkFromCoordinates(pos.latitude, pos.longitude);
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final parts = [
          p.street,
          p.subLocality,
          p.locality,
          p.administrativeArea,
          p.postalCode,
        ].where((s) => s != null && s.trim().isNotEmpty).toList();
        if (parts.isNotEmpty) {
          return (
            address: parts.join(', '),
            lat: pos.latitude,
            lng: pos.longitude,
            error: null,
          );
        }
      }
    } catch (_) {}

    return (
      address:
          '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}',
      lat: pos.latitude,
      lng: pos.longitude,
      error: null,
    );
  } catch (e) {
    return (
      address: null,
      lat: null,
      lng: null,
      error: 'Could not get location: $e'
    );
  }
}
