import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../models/threadloop_models.dart';
import '../../services/backblaze_service.dart';
import '../../services/threadloop_store.dart';
import '../../widgets/design_components.dart';
import '../../widgets/shop_tab.dart';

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
                  'Recycler · ${store.recyclerVerificationStatus} · Score ${store.greenScore}/100',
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
              _PoolsAndGateTab(),
              _BatchesTab(),
              const ShopTab(),
              _RecyclerProfileTab(),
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
                icon: Icon(Icons.storefront_outlined),
                selectedIcon:
                    Icon(Icons.storefront, color: ThreadLoopColors.green700),
                label: 'Shop',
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

class _PoolsAndGateTab extends StatelessWidget {
  StatusTone _poolTone(PoolStatus status) => switch (status) {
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
        // Delivered and declined pools disappear from Pools & Gate
        final activePools = store.pools
            .where((p) =>
                p.status != PoolStatus.delivered &&
                p.status != PoolStatus.declined &&
                (p.recyclerId == null || p.recyclerId == store.userId))
            .toList();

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
            if (activePools.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: ThreadLoopColors.white,
                  borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                  border: Border.all(color: ThreadLoopColors.line),
                ),
                child: const Text(
                  'All pools received. Check the Batches tab to process your input batches.',
                  style: TextStyle(color: ThreadLoopColors.muted),
                ),
              )
            else
              ...activePools.map((pool) {
                final isDeclined = pool.status == PoolStatus.declined;
                final canRespond =
                    pool.recyclerAccepted == null && !isDeclined;
                final isWaitingForDispatch =
                    pool.status == PoolStatus.waitingForDispatch;
                final canReceive = pool.status == PoolStatus.dispatched;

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
                          Expanded(
                            child: Text(
                              '${pool.id} · ${pool.areaCell}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          StatusChip(
                            label: pool.status.label,
                            tone: _poolTone(pool.status),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${pool.category.label} · ${pool.targetProduct}',
                        style: const TextStyle(
                            color: ThreadLoopColors.muted, fontSize: 13),
                      ),
                      const SizedBox(height: 10),
                      PoolBar(
                        totalKg: pool.totalKg,
                        thresholdKg: pool.thresholdKg,
                        color: isDeclined
                            ? ThreadLoopColors.problemText
                            : ThreadLoopColors.green600,
                      ),
                      if (canRespond) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  showDialog<void>(
                                    context: context,
                                    builder: (dCtx) => AlertDialog(
                                      title: Text('Decline ${pool.id}?'),
                                      content: Text(
                                        'Are you sure you want to decline pool ${pool.id} (${pool.areaCell})? It will be sent back to Admin.',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(dCtx).pop(),
                                          child: const Text('Cancel'),
                                        ),
                                        FilledButton(
                                          onPressed: () {
                                            Navigator.of(dCtx).pop();
                                            store.respondToPool(pool, false);
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                    'Pool ${pool.id} declined'),
                                              ),
                                            );
                                          },
                                          style: FilledButton.styleFrom(
                                            backgroundColor:
                                                ThreadLoopColors.problemText,
                                          ),
                                          child: const Text('Confirm Decline'),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: ThreadLoopColors.problemText,
                                  side: const BorderSide(
                                      color: ThreadLoopColors.problemText),
                                ),
                                child: const Text('Decline'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton(
                                onPressed: () {
                                  store.respondToPool(pool, true);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Accepted ${pool.id} · Waiting for collector dispatch',
                                      ),
                                    ),
                                  );
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: ThreadLoopColors.green700,
                                ),
                                child: const Text('Accept Pool'),
                              ),
                            ),
                          ],
                        ),
                      ] else if (isWaitingForDispatch) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: OutlinedButton.icon(
                            onPressed: null,
                            icon: const Icon(Icons.hourglass_top, size: 18),
                            label: const Text('Waiting for Dispatch'),
                            style: OutlinedButton.styleFrom(
                              disabledForegroundColor:
                                  ThreadLoopColors.attentionText,
                              side: const BorderSide(
                                  color: ThreadLoopColors.lineStrong),
                            ),
                          ),
                        ),
                      ] else if (canReceive) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: FilledButton.icon(
                            onPressed: () =>
                                _openReceiveLotDialog(context, pool),
                            icon: const Icon(Icons.inventory_outlined, size: 18),
                            label: const Text('Receive Lot'),
                            style: FilledButton.styleFrom(
                              backgroundColor: ThreadLoopColors.green700,
                            ),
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

  void _openReceiveLotDialog(BuildContext context, PoolItem pool) {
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
                  Text('Receive Lot · ${pool.id}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    'Item: ${pool.targetProduct}',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: ThreadLoopColors.muted,
                    ),
                  ),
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
                        final lot = ThreadLoopStore.instance
                            .receivePoolAtGate(pool, kg);
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                'Input Batch ${lot.id} received (${lot.kgReceived.toStringAsFixed(1)} kg)'),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                          backgroundColor: ThreadLoopColors.green700),
                      child: const Text('Confirm Receive Lot'),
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

class _BatchesTab extends StatefulWidget {
  @override
  State<_BatchesTab> createState() => _BatchesTabState();
}

class _BatchesTabState extends State<_BatchesTab> {
  String? _selectedInputBatchId;
  final _qtyCtrl = TextEditingController();

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final usedInputBatches = store.batches
            .map((b) => b.inputBatchNumber.trim().toUpperCase())
            .toSet();
        final lots = store.lots
            .where((l) => !usedInputBatches.contains(l.id.toUpperCase()))
            .toList();
        final validSelectedId = lots.any((l) => l.id == _selectedInputBatchId)
            ? _selectedInputBatchId
            : (lots.isNotEmpty ? lots.first.id : null);

        final selectedLot = validSelectedId == null
            ? null
            : lots.firstWhere((l) => l.id == validSelectedId);
        final autoItemMade = selectedLot?.targetProduct ?? '';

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
                  const Text(
                    'Generate Output Batch',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: validSelectedId,
                    isExpanded: true,
                    hint: const Text('No input batch available'),
                    decoration: InputDecoration(
                      labelText: 'Select Input Batch',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                      ),
                    ),
                    items: lots
                        .map(
                          (l) => DropdownMenuItem<String>(
                            value: l.id,
                            child: Text(
                              '${l.id} · ${l.targetProduct}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: lots.isEmpty
                        ? null
                        : (val) {
                            setState(() => _selectedInputBatchId = val);
                          },
                  ),
                  if (selectedLot != null) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Item Made (set by Admin)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: ThreadLoopColors.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        color: ThreadLoopColors.mint50,
                        borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                        border: Border.all(color: ThreadLoopColors.mint100),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.lock_outline,
                              size: 16, color: ThreadLoopColors.green700),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              autoItemMade,
                              style: const TextStyle(
                                color: ThreadLoopColors.ink,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _qtyCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Quantity Generated',
                        hintText: 'e.g. 120',
                        border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(ThreadLoopRadii.sm),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: () {
                          final qty = double.tryParse(_qtyCtrl.text.trim());
                          if (qty == null || qty <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Enter quantity generated before clicking OK.')),
                            );
                            return;
                          }
                          final created = store.generateOutputBatch(
                            inputBatchNumber: validSelectedId!,
                            itemMade: autoItemMade,
                            quantityGenerated: qty,
                            quantityUnit: 'qty',
                          );
                          _qtyCtrl.clear();
                          showDialog<void>(
                            context: context,
                            builder: (dCtx) => AlertDialog(
                              title: const Text('Notified to Admin'),
                              content: Text(
                                'Output Batch ${created.outputBatchNumber} (${created.itemMade} · ${qty.toStringAsFixed(0)} pcs) has been sent to Admin.',
                              ),
                              actions: [
                                FilledButton(
                                  onPressed: () => Navigator.of(dCtx).pop(),
                                  style: FilledButton.styleFrom(
                                      backgroundColor:
                                          ThreadLoopColors.green700),
                                  child: const Text('Done'),
                                ),
                              ],
                            ),
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: ThreadLoopColors.green700,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(ThreadLoopRadii.sm),
                          ),
                        ),
                        child: const Text(
                          'OK',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text('Output Batches',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ...store.batches.where((b) => !b.collected).map((b) {
              final unitLabel = b.quantityUnit == 'kg' ? 'kg' : 'pcs';
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: ThreadLoopColors.white,
                  borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                  border: Border.all(color: ThreadLoopColors.line),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                  onTap: () {
                    showModalBottomSheet<void>(
                      context: context,
                      backgroundColor: ThreadLoopColors.paper,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                            top: Radius.circular(ThreadLoopRadii.lg)),
                      ),
                      builder: (sCtx) => Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.outputBatchNumber,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Input: ${b.inputBatchNumber} · ${b.itemMade} (${b.outputKg.toStringAsFixed(1)} $unitLabel)',
                              style: const TextStyle(
                                  color: ThreadLoopColors.muted),
                            ),
                            const SizedBox(height: 16),
                            Center(
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: ThreadLoopColors.white,
                                  borderRadius: BorderRadius.circular(
                                      ThreadLoopRadii.md),
                                  border:
                                      Border.all(color: ThreadLoopColors.line),
                                ),
                                child: QrImageView(
                                  data: b.qrToken,
                                  version: QrVersions.auto,
                                  size: 176,
                                  backgroundColor: ThreadLoopColors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Center(
                              child: Text(
                                b.qrToken,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: ThreadLoopColors.ink,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Center(
                              child: Text(
                                'Show this QR to the Collector to verify, approve payment, and mark collected.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: ThreadLoopColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                b.outputBatchNumber,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: ThreadLoopColors.green700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Input: ${b.inputBatchNumber} · ${b.itemMade} (${b.outputKg.toStringAsFixed(1)} $unitLabel)',
                                style: const TextStyle(
                                  color: ThreadLoopColors.ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const StatusChip(label: 'Notified', tone: StatusTone.ok),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class _RecyclerProfileTab extends StatefulWidget {
  @override
  State<_RecyclerProfileTab> createState() => _RecyclerProfileTabState();
}

class _RecyclerProfileTabState extends State<_RecyclerProfileTab> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _orgCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _bankAccountCtrl;
  late final TextEditingController _ifscCtrl;
  late final TextEditingController _licenseCtrl;
  late final TextEditingController _capacityCtrl;
  late final TextEditingController _minLotCtrl;
  late final List<TextEditingController> _productCtrls;
  late final List<TextEditingController> _productPriceCtrls;
  late String _pdfName;
  late String _b2Key;
  String? _pdfPath;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = ThreadLoopStore.instance;
    _nameCtrl = TextEditingController(text: s.userName);
    _orgCtrl = TextEditingController(text: s.userOrg);
    _phoneCtrl = TextEditingController(text: s.userPhone);
    _addressCtrl = TextEditingController(text: s.userAddress);
    _bankAccountCtrl = TextEditingController(text: s.userBankAccount);
    _ifscCtrl = TextEditingController(text: s.userIfscCode);
    _licenseCtrl = TextEditingController(text: s.recyclerLicenseNo);
    _capacityCtrl =
        TextEditingController(text: s.recyclerCapacityKg.toStringAsFixed(0));
    _minLotCtrl =
        TextEditingController(text: s.recyclerMinLotKg.toStringAsFixed(0));
    _pdfName = s.recyclerLicensePdfName;
    _b2Key = s.recyclerLicenseB2Key;
    _pdfPath = s.recyclerLicensePdfPath;
    final prods = s.recyclerProductsMade.isEmpty
        ? [RecyclerProduct(name: 'Recycled Cotton Yarn', priceInr: 180)]
        : s.recyclerProductsMade;
    _productCtrls =
        prods.map((p) => TextEditingController(text: p.name)).toList();
    _productPriceCtrls = prods
        .map((p) => TextEditingController(text: p.priceInr.toString()))
        .toList();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _orgCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _bankAccountCtrl.dispose();
    _ifscCtrl.dispose();
    _licenseCtrl.dispose();
    _capacityCtrl.dispose();
    _minLotCtrl.dispose();
    for (final c in _productCtrls) {
      c.dispose();
    }
    for (final c in _productPriceCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result == null || result.files.isEmpty) return;
    final picked = result.files.first;
    final path = picked.path;
    if (path == null) return;
    final uploaded = await BackblazeService.prepareOrUploadLicensePdf(
      filePath: path,
      fileName: picked.name,
      userId: ThreadLoopStore.instance.userId.isEmpty
          ? 'recycler'
          : ThreadLoopStore.instance.userId,
    );
    if (!mounted) return;
    setState(() {
      _pdfName = uploaded.fileName;
      _b2Key = uploaded.b2Key;
      _pdfPath = path;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await ThreadLoopStore.instance.updateRecyclerProfile(
      name: _nameCtrl.text,
      phone: _phoneCtrl.text,
      orgName: _orgCtrl.text,
      address: _addressCtrl.text,
      bankAccount: _bankAccountCtrl.text,
      ifscCode: _ifscCtrl.text,
      licenseNo: _licenseCtrl.text,
      licensePdfName: _pdfName,
      licenseB2Key: _b2Key,
      licensePdfPath: _pdfPath,
      productsMade: List.generate(
        _productCtrls.length,
        (i) => RecyclerProduct(
          name: _productCtrls[i].text,
          priceInr: int.tryParse(_productPriceCtrls[i].text.trim()) ?? 0,
        ),
      ),
      capacityKg: double.tryParse(_capacityCtrl.text) ?? 2000,
      minLotKg: double.tryParse(_minLotCtrl.text) ?? 100,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Recycler profile saved'),
        backgroundColor: ThreadLoopColors.forest900,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final kgIn = store.lots.fold<double>(0, (s, l) => s + l.kgReceived);
        final kgOut = store.batches.fold<double>(0, (s, b) => s + b.outputKg);
        final kgReject =
            store.batches.fold<double>(0, (s, b) => s + b.rejectKg);
        final lossPct = kgIn > 0
            ? ((1 - ((kgOut + kgReject) / kgIn)) * 100).clamp(0, 100)
            : 0.0;
        final flagged = lossPct > 20 && kgOut > 0;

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
                      const Text(
                        'Recycler Profile',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      StatusChip(
                        label: store.recyclerVerificationStatus,
                        tone: store.recyclerVerificationStatus == 'Approved'
                            ? StatusTone.ok
                            : StatusTone.attention,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _editField(_nameCtrl, 'Full name'),
                  const SizedBox(height: 10),
                  _editField(_orgCtrl, 'Mill / Recycling Unit Name'),
                  const SizedBox(height: 10),
                  _editField(_phoneCtrl, 'Phone number',
                      keyboardType: TextInputType.phone),
                  const SizedBox(height: 10),
                  _editField(_addressCtrl, 'Address'),
                  const SizedBox(height: 10),
                  _editField(_bankAccountCtrl, 'Bank Account Number',
                      keyboardType: TextInputType.number),
                  const SizedBox(height: 10),
                  _editField(_ifscCtrl, 'IFSC Code'),
                  const SizedBox(height: 10),
                  _editField(_licenseCtrl, 'License Number'),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ThreadLoopColors.paper,
                      borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                      border: Border.all(color: ThreadLoopColors.line),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.picture_as_pdf_outlined,
                            color: ThreadLoopColors.green700),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _pdfName.isEmpty
                                    ? 'No license PDF uploaded'
                                    : _pdfName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                              if (_b2Key.isNotEmpty)
                                Text(
                                  'B2: $_b2Key',
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 11,
                                    color: ThreadLoopColors.muted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: _pickPdf,
                          child: const Text('Upload PDF'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _editField(
                            _capacityCtrl, 'Monthly Capacity (kg)',
                            keyboardType: TextInputType.number),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _editField(_minLotCtrl, 'Min Lot (kg)',
                            keyboardType: TextInputType.number),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Products made & price (₹)',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600)),
                      IconButton(
                        tooltip: 'Add product',
                        onPressed: () {
                          setState(() {
                            _productCtrls.add(TextEditingController());
                            _productPriceCtrls.add(TextEditingController());
                          });
                        },
                        icon: const Icon(Icons.add_circle_outline,
                            color: ThreadLoopColors.green700),
                      ),
                    ],
                  ),
                  for (int i = 0; i < _productCtrls.length; i++) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: _editField(
                              _productCtrls[i],
                              'Product ${i + 1}',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 1,
                            child: _editField(
                              _productPriceCtrls[i],
                              'Price ₹',
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          if (_productCtrls.length > 1)
                            IconButton(
                              onPressed: () {
                                setState(() {
                                  _productCtrls[i].dispose();
                                  _productPriceCtrls[i].dispose();
                                  _productCtrls.removeAt(i);
                                  _productPriceCtrls.removeAt(i);
                                });
                              },
                              icon: const Icon(Icons.remove_circle_outline,
                                  color: ThreadLoopColors.problemText),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: ThreadLoopColors.green700,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(ThreadLoopRadii.sm),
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
                          : const Text('Save Profile',
                              style: TextStyle(fontWeight: FontWeight.w600)),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Monthly Mass Balance & Analytics',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusChip(
                        label: flagged ? 'Flagged (>20%)' : 'Clean',
                        tone: flagged ? StatusTone.problem : StatusTone.ok,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _metricRow(
                      'Lots received (kgIn)', '${kgIn.toStringAsFixed(1)} kg'),
                  _metricRow(
                      'Output batches generated', '${store.batches.length}'),
                  _metricRow('Free capacity',
                      '${store.recyclerFreeCapacityKg.toStringAsFixed(0)} kg'),
                  const Divider(height: 20),
                  _metricRow('Green Score', '${store.greenScore} / 100'),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _editField(
    TextEditingController ctrl,
    String label, {
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
        ),
      ),
    );
  }

  Widget _metricRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label,
                style: const TextStyle(color: ThreadLoopColors.muted)),
          ),
          const SizedBox(width: 8),
          Text(value,
              style: const TextStyle(
                  fontFamily: 'monospace', fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
