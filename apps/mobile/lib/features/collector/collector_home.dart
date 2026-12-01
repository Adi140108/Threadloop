import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../models/threadloop_models.dart';
import '../../services/threadloop_store.dart';
import '../../widgets/design_components.dart';
import '../../widgets/pickup_map.dart';

class CollectorHomeScreen extends StatefulWidget {
  const CollectorHomeScreen({super.key});

  @override
  State<CollectorHomeScreen> createState() => _CollectorHomeScreenState();
}

class _CollectorHomeScreenState extends State<CollectorHomeScreen> {
  bool _showMap = true;
  bool _sortNearest = false;
  bool _locating = false;
  LatLng? _myPos;
  PickupItem? _focused;

  @override
  void initState() {
    super.initState();
    _refreshDistances(requestPermission: false);
  }

  /// Gets the collector's GPS position and recomputes each stop's distance.
  /// Returns an error message, or null on success.
  Future<String?> _refreshDistances({required bool requestPermission}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return 'Turn on location services to sort by nearest.';
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && requestPermission) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return 'Location permission is needed to sort by nearest.';
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );
      final me = LatLng(pos.latitude, pos.longitude);
      for (final p in ThreadLoopStore.instance.myCollectorStops) {
        if (p.lat == null || p.lng == null) continue;
        p.distanceKm = Geolocator.distanceBetween(
                pos.latitude, pos.longitude, p.lat!, p.lng!) /
            1000;
      }
      if (mounted) setState(() => _myPos = me);
      return null;
    } catch (e) {
      return 'Could not get your location: $e';
    }
  }

  Future<void> _sortByNearest() async {
    setState(() => _locating = true);
    final err = await _refreshDistances(requestPermission: true);
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (err == null) _sortNearest = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Stops sorted — nearest to you is on top'),
      ),
    );
  }

  /// Opens the whole remaining route (in list order) in Google Maps.
  Future<void> _openFullRoute(List<PickupItem> stops) async {
    final pending = stops
        .where((p) => p.status != PickupStatus.collected)
        .map((p) =>
            (p.lat != null && p.lng != null) ? '${p.lat},${p.lng}' : p.address)
        .toList();
    if (pending.isEmpty) return;
    final dest = Uri.encodeComponent(pending.last);
    final waypoints = pending.length > 1
        ? '&waypoints=${Uri.encodeComponent(pending.sublist(0, pending.length - 1).join('|'))}'
        : '';
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$dest$waypoints&travelmode=driving',
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Google Maps')),
      );
    }
  }

  Future<void> _openDirections(BuildContext context, PickupItem p) async {
    final dest = (p.lat != null && p.lng != null)
        ? '${p.lat},${p.lng}'
        : Uri.encodeComponent(p.address);
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$dest',
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open maps for ${p.address}')),
      );
    }
  }

  Future<void> _openFactoryDirections(BuildContext context) async {
    final store = ThreadLoopStore.instance;
    final dest = Uri.encodeComponent(store.recyclerFactoryAddress);
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$dest',
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Could not open maps for ${store.recyclerFactoryAddress}')),
      );
    }
  }

  Future<void> _scanOutputBatchQr(BuildContext context) async {
    final batch = await Navigator.of(context).push<OutputBatch>(
      MaterialPageRoute<OutputBatch>(
        builder: (_) => const _OutputBatchQrScannerPage(),
      ),
    );
    if (batch == null || !context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ThreadLoopColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(ThreadLoopRadii.lg)),
      ),
      builder: (_) => _VerifyOutputBatchSheet(batch: batch),
    );
  }

  Future<void> _scanAndVerify(BuildContext context, PickupItem pickup) async {
    final scanned = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => _QrScannerPage(expectedPickup: pickup),
      ),
    );
    if (scanned == true && context.mounted) {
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

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        // Only the manufacturers in pools assigned to this collector.
        // Hide rejected/cancelled; sort by distance (GPS-based after "Nearest").
        final myPools = store.myCollectorPools;
        final stops = store.myCollectorStops
            .where((p) =>
                p.status != PickupStatus.rejected &&
                p.status != PickupStatus.cancelled)
            .toList()
          ..sort((a, b) {
            if (_sortNearest) {
              final ac = a.status == PickupStatus.collected ? 1 : 0;
              final bc = b.status == PickupStatus.collected ? 1 : 0;
              if (ac != bc) return ac - bc;
            }
            return a.distanceKm.compareTo(b.distanceKm);
          });

        final totalKm = stops.fold<double>(0, (s, p) => s + p.distanceKm);
        final allStopsCollected = stops.isNotEmpty &&
            stops.every((p) => p.status == PickupStatus.collected);
        final hasPendingDelivery =
            myPools.any((p) => p.status != PoolStatus.delivered);
        final hasDeliveredPool =
            myPools.any((p) => p.status == PoolStatus.delivered);
        final uncollectedBatches =
            store.batches.where((b) => !b.collected).toList();

        return Scaffold(
          backgroundColor: ThreadLoopColors.paper,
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
          body: _showMap
              ? _buildMapView(context, stops, totalKm)
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _viewToggle(stops, totalKm),
                    const SizedBox(height: 4),
                    const SizedBox(height: 16),
                    if (allStopsCollected && hasPendingDelivery) ...[
                      _DeliverToFactoryCard(
                        factoryName: store.recyclerFactoryName,
                        factoryAddress: store.recyclerFactoryAddress,
                        factoryPhone: store.recyclerFactoryPhone,
                        onDirections: () => _openFactoryDirections(context),
                      ),
                      const SizedBox(height: 16),
                    ] else if (allStopsCollected && hasDeliveredPool) ...[
                      _CollectOutputProductCard(
                        factoryName: store.recyclerFactoryName,
                        factoryAddress: store.recyclerFactoryAddress,
                        pendingBatchCount: uncollectedBatches.length,
                        onScanOutputQr: uncollectedBatches.isNotEmpty
                            ? () => _scanOutputBatchQr(context)
                            : null,
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      _sortNearest
                          ? 'Pickup Stops (nearest to you first)'
                          : 'Pickup Stops (${myPools.length} pool${myPools.length == 1 ? '' : 's'})',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: ThreadLoopColors.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (stops.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: ThreadLoopColors.white,
                          borderRadius:
                              BorderRadius.circular(ThreadLoopRadii.md),
                          border: Border.all(color: ThreadLoopColors.line),
                        ),
                        child: const Text(
                          'No pool assigned to you yet. Stops appear here once Admin creates a pool for you.',
                          style: TextStyle(color: ThreadLoopColors.muted),
                        ),
                      )
                    else
                      ...List.generate(stops.length, (i) {
                        final p = stops[i];
                        final isCollected = p.status == PickupStatus.collected;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: ThreadLoopColors.white,
                            borderRadius:
                                BorderRadius.circular(ThreadLoopRadii.md),
                            border:
                                Border.all(color: ThreadLoopColors.lineStrong),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Stop #${i + 1} · ${p.sellerName}',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: ThreadLoopColors.ink,
                                      ),
                                    ),
                                  ),
                                  StatusChip(
                                    label: p.status.label,
                                    tone: isCollected
                                        ? StatusTone.ok
                                        : StatusTone.attention,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      p.address,
                                      style: const TextStyle(
                                        color: ThreadLoopColors.muted,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: ThreadLoopColors.mint50,
                                      borderRadius: BorderRadius.circular(
                                          ThreadLoopRadii.pill),
                                    ),
                                    child: Text(
                                      '${p.distanceKm.toStringAsFixed(1)} km',
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: ThreadLoopColors.green700,
                                      ),
                                    ),
                                  ),
                                ],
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
                              if (!isCollected) ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: SizedBox(
                                        height: 48,
                                        child: FilledButton.icon(
                                          onPressed: () =>
                                              _scanAndVerify(context, p),
                                          icon: const Icon(
                                              Icons.qr_code_scanner,
                                              size: 18),
                                          label: const Text('Scan QR & Verify'),
                                          style: FilledButton.styleFrom(
                                            backgroundColor:
                                                ThreadLoopColors.green700,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      ThreadLoopRadii.sm),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    SizedBox(
                                      width: 48,
                                      height: 48,
                                      child: OutlinedButton(
                                        onPressed: () =>
                                            _openDirections(context, p),
                                        style: OutlinedButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          foregroundColor:
                                              ThreadLoopColors.green700,
                                          side: const BorderSide(
                                              color: ThreadLoopColors.green700),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                                ThreadLoopRadii.sm),
                                          ),
                                        ),
                                        child: const Icon(
                                            Icons.location_on_outlined,
                                            size: 22),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                  ],
                ),
        );
      },
    );
  }

  Widget _viewToggle(List<PickupItem> stops, double totalKm) {
    return Row(
      children: [
        Expanded(
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                  value: true,
                  icon: Icon(Icons.map_outlined, size: 18),
                  label: Text('Map')),
              ButtonSegment(
                  value: false,
                  icon: Icon(Icons.list_alt_outlined, size: 18),
                  label: Text('List')),
            ],
            selected: {_showMap},
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: ThreadLoopColors.mint100,
              selectedForegroundColor: ThreadLoopColors.forest900,
            ),
            onSelectionChanged: (v) => setState(() => _showMap = v.first),
          ),
        ),
        const SizedBox(width: 8),
        FilterChip(
          selected: _sortNearest,
          showCheckmark: false,
          avatar: _locating
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(Icons.near_me_outlined,
                  size: 18,
                  color: _sortNearest
                      ? ThreadLoopColors.forest900
                      : ThreadLoopColors.green700),
          label: const Text('Nearest'),
          selectedColor: ThreadLoopColors.mint100,
          onSelected: _locating ? null : (_) => _sortByNearest(),
        ),
      ],
    );
  }

  Widget _buildMapView(
      BuildContext context, List<PickupItem> stops, double totalKm) {
    final located = stops.where((p) => pickupLatLng(p) != null).toList();
    final points = [
      ...located.map((p) => pickupLatLng(p)!),
      if (_myPos != null) _myPos!,
    ];
    final MapOptions options = points.length >= 2
        ? MapOptions(
            initialCameraFit: CameraFit.coordinates(
              coordinates: points,
              padding: const EdgeInsets.fromLTRB(40, 60, 40, 200),
              maxZoom: 15,
            ),
            onTap: (_, __) => setState(() => _focused = null),
          )
        : MapOptions(
            initialCenter: points.isNotEmpty ? points.first : kTiruppurCenter,
            initialZoom: 14,
          );
    final focused =
        _focused != null && stops.contains(_focused) ? _focused : null;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: _viewToggle(stops, totalKm),
        ),
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                key: ValueKey(
                    'collector-map-${located.length}-${_myPos != null}'),
                options: options,
                children: [
                  threadLoopTileLayer(),
                  MarkerLayer(
                    markers: [
                      if (_myPos != null)
                        Marker(
                          point: _myPos!,
                          width: 22,
                          height: 22,
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF2563EB),
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: ThreadLoopColors.white, width: 3),
                              boxShadow: const [
                                BoxShadow(
                                    color: Color(0x552563EB), blurRadius: 8),
                              ],
                            ),
                          ),
                        ),
                      for (var i = 0; i < stops.length; i++)
                        if (pickupLatLng(stops[i]) != null)
                          pinMarker(
                            point: pickupLatLng(stops[i])!,
                            size: stops[i] == focused ? 48 : 40,
                            pin: MapPin(
                              color: stops[i].status == PickupStatus.collected
                                  ? kPinSelectedGreen
                                  : pinColorForPickup(stops[i]),
                              label: '${i + 1}',
                              done: stops[i].status == PickupStatus.collected,
                              size: stops[i] == focused ? 48 : 40,
                            ),
                            onTap: () => setState(() => _focused = stops[i]),
                          ),
                    ],
                  ),
                  threadLoopAttribution(),
                ],
              ),
              Positioned(
                top: 10,
                left: 10,
                child: MapLegend(
                  entries: [
                    ...materialLegendEntries(includeSelected: false),
                    const LegendEntry('Collected', kPinSelectedGreen),
                    const LegendEntry('You', Color(0xFF2563EB)),
                  ],
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: ThreadLoopColors.forest900,
                        borderRadius:
                            BorderRadius.circular(ThreadLoopRadii.pill),
                      ),
                      child: Text(
                        '${stops.length} stops${_myPos != null ? ' · ${totalKm.toStringAsFixed(1)} km' : ''}',
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          color: ThreadLoopColors.mint300,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (stops.any((p) => p.status != PickupStatus.collected))
                      FilledButton.icon(
                        onPressed: () => _openFullRoute(stops),
                        icon: const Icon(Icons.route_outlined, size: 18),
                        label: const Text('Route in Google Maps'),
                        style: FilledButton.styleFrom(
                          backgroundColor: ThreadLoopColors.green700,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                  ],
                ),
              ),
              if (stops.isEmpty)
                Center(
                  child: Container(
                    margin: const EdgeInsets.all(32),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: ThreadLoopColors.white,
                      borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                    ),
                    child: const Text(
                      'No pool assigned to you yet. Stops appear here once Admin creates a pool for you.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              if (focused != null)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: _stopCard(context, focused, stops.indexOf(focused)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stopCard(BuildContext context, PickupItem p, int index) {
    final isCollected = p.status == PickupStatus.collected;
    return Material(
      elevation: 6,
      color: ThreadLoopColors.white,
      borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Stop #${index + 1} · ${p.sellerName}',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
                StatusChip(
                  label: p.status.label,
                  tone: isCollected ? StatusTone.ok : StatusTone.attention,
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(p.address,
                style: const TextStyle(
                    fontSize: 12, color: ThreadLoopColors.muted)),
            const SizedBox(height: 6),
            Text(
              '${pickupMaterialLabel(p)} · ${p.declaredKg.toStringAsFixed(1)} kg · ₹${p.finalInr ?? p.estInr}'
              '${_myPos != null ? ' · ${p.distanceKm.toStringAsFixed(1)} km away' : ''}',
              style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  fontWeight: FontWeight.w700),
            ),
            if (!isCollected) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openDirections(context, p),
                      icon: const Icon(Icons.directions_outlined, size: 18),
                      label: const Text('Directions'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ThreadLoopColors.green700,
                        side:
                            const BorderSide(color: ThreadLoopColors.green700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _scanAndVerify(context, p),
                      icon: const Icon(Icons.qr_code_scanner, size: 18),
                      label: const Text('Scan QR'),
                      style: FilledButton.styleFrom(
                          backgroundColor: ThreadLoopColors.green700),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QrScannerPage extends StatefulWidget {
  const _QrScannerPage({required this.expectedPickup});
  final PickupItem expectedPickup;

  @override
  State<_QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<_QrScannerPage> {
  bool _handled = false;
  String? _mismatchMsg;

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;
      if (raw == widget.expectedPickup.qrToken ||
          raw.contains(widget.expectedPickup.id)) {
        _handled = true;
        Navigator.of(context).pop(true);
        return;
      } else {
        setState(() {
          _mismatchMsg =
              'Scanned "$raw" — expected ${widget.expectedPickup.qrToken}';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.expectedPickup;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: ThreadLoopColors.forest900,
        foregroundColor: ThreadLoopColors.white,
        title: Text('Scan QR · ${p.id}'),
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(onDetect: _onDetect),
                Center(
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: ThreadLoopColors.mint300,
                        width: 2.5,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                if (_mismatchMsg != null)
                  Positioned(
                    bottom: 16,
                    left: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ThreadLoopColors.problemBg,
                        borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                      ),
                      child: Text(
                        _mismatchMsg!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: ThreadLoopColors.problemText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            color: ThreadLoopColors.forest900,
            padding: const EdgeInsets.all(16),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Point camera at ${p.sellerName}\'s QR (${p.qrToken})',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: ThreadLoopColors.mist,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ThreadLoopColors.white,
                      side: BorderSide(
                          color: ThreadLoopColors.mint300.withOpacity(0.5)),
                    ),
                    child: const Text('Manual / Demo QR Match'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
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
  late bool _verified;
  late bool _paymentApproved;
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _weighedKg = widget.pickup.verifiedKg ?? widget.pickup.declaredKg;
    _isSorted = widget.pickup.category != WasteCategory.unsorted;
    _verified = widget.pickup.verifiedKg != null;
    _paymentApproved = widget.pickup.paymentApproved;
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _confirmReject(BuildContext context, PickupItem p) {
    showDialog<void>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text('Reject ${p.id}?'),
        content: Text(
          'Are you sure you want to reject pickup ${p.id} from ${p.sellerName}? It will be removed from your stops.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final reason = _noteCtrl.text.trim().isEmpty
                  ? 'Contaminated / mismatch at pickup'
                  : _noteCtrl.text.trim();
              Navigator.of(dCtx).pop();
              ThreadLoopStore.instance.rejectPickup(pickup: p, reason: reason);
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${p.id} rejected')),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: ThreadLoopColors.problemText,
            ),
            child: const Text('Confirm Reject'),
          ),
        ],
      ),
    );
  }

  void _openPaymentApprovalPopup(
    BuildContext context,
    PickupItem p,
    int finalInr,
  ) {
    showDialog<void>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Payment Approval'),
        content: Text(
          'Approve payout of ₹$finalInr to ${p.sellerName} for ${_weighedKg.toStringAsFixed(1)} kg?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ThreadLoopStore.instance.approvePickupPayment(p);
              Navigator.of(dCtx).pop();
              setState(() {
                _paymentApproved = true;
              });
            },
            style: FilledButton.styleFrom(
              backgroundColor: ThreadLoopColors.green700,
            ),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pickup;
    final diffRatio = ((_weighedKg - p.declaredKg).abs() / p.declaredKg);
    final needsNote = diffRatio >= 0.20;
    final verifiedCategory = !_isSorted ? WasteCategory.unsorted : p.category;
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
              onChanged: (v) => setState(() {
                _weighedKg = v;
                _verified = false;
                _paymentApproved = false;
              }),
            ),
            const SizedBox(height: 12),
            if (p.category != WasteCategory.unsorted)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Sorted (as declared)'),
                subtitle: const Text(
                    'Turn off to downgrade to Unsorted (₹22/kg). Upgrades require admin.'),
                value: _isSorted,
                onChanged: (v) => setState(() {
                  _isSorted = v;
                  _verified = false;
                  _paymentApproved = false;
                }),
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
                onChanged: (_) => setState(() {}),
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
              isVerified: _verified,
            ),
            const SizedBox(height: 14),
            if (_paymentApproved)
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton.icon(
                  onPressed: () {
                    ThreadLoopStore.instance.collectPickup(p);
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${p.id} marked Collected')),
                    );
                  },
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text(
                    'Collected',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: ThreadLoopColors.green700,
                  ),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton(
                        onPressed: (needsNote && _noteCtrl.text.trim().isEmpty)
                            ? null
                            : () {
                                ThreadLoopStore.instance.verifyPickupDetails(
                                  pickup: p,
                                  verifiedKg: _weighedKg,
                                  isSorted: _isSorted,
                                  note: _noteCtrl.text.trim(),
                                );
                                setState(() {
                                  _verified = true;
                                });
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: _verified
                              ? ThreadLoopColors.forest800
                              : ThreadLoopColors.green700,
                        ),
                        child: Text(
                          _verified ? 'Verified ✓' : 'Verify',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton(
                        onPressed: _verified
                            ? () =>
                                _openPaymentApprovalPopup(context, p, finalInr)
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: ThreadLoopColors.green700,
                          disabledBackgroundColor: ThreadLoopColors.line,
                          disabledForegroundColor: ThreadLoopColors.muted,
                        ),
                        child: const Text(
                          'Payment',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: () => _confirmReject(context, p),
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

class _DeliverToFactoryCard extends StatelessWidget {
  const _DeliverToFactoryCard({
    required this.factoryName,
    required this.factoryAddress,
    required this.factoryPhone,
    required this.onDirections,
  });

  final String factoryName;
  final String factoryAddress;
  final String factoryPhone;
  final VoidCallback onDirections;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ThreadLoopColors.mint50,
        borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
        border: Border.all(color: ThreadLoopColors.green700, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Deliver to Recycling Factory',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: ThreadLoopColors.forest900,
                ),
              ),
              StatusChip(
                label: 'Ready for Dropoff',
                tone: StatusTone.attention,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            factoryName,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: ThreadLoopColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            factoryAddress,
            style: const TextStyle(color: ThreadLoopColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 2),
          Text(
            'Phone: $factoryPhone',
            style: const TextStyle(
              fontFamily: 'monospace',
              color: ThreadLoopColors.ink,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: ThreadLoopColors.white,
              borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
              border: Border.all(color: ThreadLoopColors.line),
            ),
            child: const Row(
              children: [
                Icon(Icons.hourglass_top_rounded,
                    size: 16, color: ThreadLoopColors.muted),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Waiting for Recycler to Receive Lot',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ThreadLoopColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: onDirections,
              icon: const Icon(Icons.directions_outlined),
              label: const Text('Directions to Factory'),
              style: FilledButton.styleFrom(
                backgroundColor: ThreadLoopColors.green700,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CollectOutputProductCard extends StatelessWidget {
  const _CollectOutputProductCard({
    required this.factoryName,
    required this.factoryAddress,
    required this.pendingBatchCount,
    required this.onScanOutputQr,
  });

  final String factoryName;
  final String factoryAddress;
  final int pendingBatchCount;
  final VoidCallback? onScanOutputQr;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ThreadLoopColors.white,
        borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
        border: Border.all(color: ThreadLoopColors.green700, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Collect Output Product',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: ThreadLoopColors.forest900,
                  ),
                ),
              ),
              StatusChip(
                label: pendingBatchCount > 0
                    ? '$pendingBatchCount batch ready'
                    : 'All collected',
                tone: pendingBatchCount > 0
                    ? StatusTone.attention
                    : StatusTone.ok,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '$factoryName · $factoryAddress',
            style: const TextStyle(color: ThreadLoopColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 10),
          if (pendingBatchCount > 0) ...[
            const Text(
              'Lot received by Recycler. Scan the Recycler output batch QR to verify, approve payment, and collect back the output product.',
              style: TextStyle(fontSize: 12, color: ThreadLoopColors.ink),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: onScanOutputQr,
                icon: const Icon(Icons.qr_code_scanner_outlined),
                label: const Text('Scan Output Batch QR'),
                style: FilledButton.styleFrom(
                  backgroundColor: ThreadLoopColors.green700,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                  ),
                ),
              ),
            ),
          ] else
            const Text(
              'All output batches collected. Waiting for Admin to assign a new pool.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: ThreadLoopColors.green700,
              ),
            ),
        ],
      ),
    );
  }
}

class _OutputBatchQrScannerPage extends StatefulWidget {
  const _OutputBatchQrScannerPage();

  @override
  State<_OutputBatchQrScannerPage> createState() =>
      _OutputBatchQrScannerPageState();
}

class _OutputBatchQrScannerPageState extends State<_OutputBatchQrScannerPage> {
  final MobileScannerController _controller = MobileScannerController();
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleCode(String raw) {
    if (_handled) return;
    final trimmed = raw.trim();
    final batches =
        ThreadLoopStore.instance.batches.where((b) => !b.collected).toList();
    OutputBatch? match;
    for (final b in batches) {
      if (trimmed == b.qrToken ||
          trimmed == b.outputBatchNumber ||
          trimmed.contains(b.outputBatchNumber)) {
        match = b;
        break;
      }
    }
    if (match != null) {
      _handled = true;
      Navigator.of(context).pop(match);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No pending output batch found for "$trimmed"')),
      );
    }
  }

  Future<void> _enterCodeManually() async {
    final batches =
        ThreadLoopStore.instance.batches.where((b) => !b.collected).toList();
    final ctrl = TextEditingController(
      text: batches.isNotEmpty ? batches.first.qrToken : '',
    );
    final entered = await showDialog<String>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Enter Output Batch QR'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Output Batch QR token',
            hintText: 'TL-OUT-BAT-...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dCtx).pop(ctrl.text),
            style: FilledButton.styleFrom(
                backgroundColor: ThreadLoopColors.green700),
            child: const Text('Verify'),
          ),
        ],
      ),
    );
    if (entered != null && entered.trim().isNotEmpty && mounted) {
      _handleCode(entered);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: ThreadLoopColors.forest900,
        foregroundColor: ThreadLoopColors.white,
        title: const Text('Scan Output Batch QR'),
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              for (final barcode in capture.barcodes) {
                final val = barcode.rawValue;
                if (val != null && val.isNotEmpty) {
                  _handleCode(val);
                  break;
                }
              }
            },
          ),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: ThreadLoopColors.mint300, width: 3),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 32,
            child: Column(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.72),
                    borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                  ),
                  child: const Text(
                    'Point camera at the Recycler Output Batch QR',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: ThreadLoopColors.white),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _enterCodeManually,
                    icon: const Icon(Icons.keyboard_alt_outlined),
                    label: const Text('Enter QR Code / Demo Match'),
                    style: FilledButton.styleFrom(
                      backgroundColor: ThreadLoopColors.green700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifyOutputBatchSheet extends StatefulWidget {
  const _VerifyOutputBatchSheet({required this.batch});
  final OutputBatch batch;

  @override
  State<_VerifyOutputBatchSheet> createState() =>
      _VerifyOutputBatchSheetState();
}

class _VerifyOutputBatchSheetState extends State<_VerifyOutputBatchSheet> {
  late bool _verified;
  late bool _paymentApproved;

  @override
  void initState() {
    super.initState();
    _verified = widget.batch.verified;
    _paymentApproved = widget.batch.paymentApproved;
  }

  Future<void> _openPaymentApprovalPopup(
    BuildContext context,
    OutputBatch b,
    int amountInr,
  ) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Payment Approval'),
        content: Text(
          'Approve payout of ₹$amountInr to ${ThreadLoopStore.instance.recyclerFactoryName} for output batch ${b.outputBatchNumber} (${b.itemMade})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dCtx).pop(true),
            style: FilledButton.styleFrom(
                backgroundColor: ThreadLoopColors.green700),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
    if (approved == true && mounted) {
      ThreadLoopStore.instance.approveOutputBatchPayment(b);
      setState(() {
        _paymentApproved = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ThreadLoopStore.instance;
    final b = widget.batch;
    final unitLabel = b.quantityUnit == 'kg' ? 'kg' : 'pcs';
    // Lookup product price if configured, fallback to 120 INR/unit
    int unitPrice = 120;
    for (final prod in store.recyclerProductsMade) {
      if (prod.name.toLowerCase() == b.itemMade.toLowerCase() &&
          prod.priceInr > 0) {
        unitPrice = prod.priceInr;
        break;
      }
    }
    final amountInr = (b.outputKg * unitPrice).round();

    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24),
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
              color: ThreadLoopColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${b.itemMade} · ${b.outputKg.toStringAsFixed(1)} $unitLabel',
            style: const TextStyle(color: ThreadLoopColors.muted),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ThreadLoopColors.mint50,
              borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
              border: Border.all(color: ThreadLoopColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Input Batch: ${b.inputBatchNumber} (${b.kgUsed.toStringAsFixed(1)} kg used)',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Estimated Payout: ₹$amountInr',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: ThreadLoopColors.green700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_paymentApproved)
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: () {
                  store.markBatchCollected(b);
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text('Collected output batch ${b.outputBatchNumber}'),
                      backgroundColor: ThreadLoopColors.forest900,
                    ),
                  );
                },
                icon: const Icon(Icons.check_circle_outline),
                label: const Text(
                  'Collected',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: ThreadLoopColors.green700,
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: _verified
                          ? null
                          : () {
                              store.verifyOutputBatch(b);
                              setState(() => _verified = true);
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: _verified
                            ? ThreadLoopColors.forest800
                            : ThreadLoopColors.green700,
                      ),
                      child: Text(
                        _verified ? 'Verified ✓' : 'Verify',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: _verified
                          ? () =>
                              _openPaymentApprovalPopup(context, b, amountInr)
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: ThreadLoopColors.green700,
                        disabledBackgroundColor: ThreadLoopColors.line,
                        disabledForegroundColor: ThreadLoopColors.muted,
                      ),
                      child: const Text(
                        'Payment',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
