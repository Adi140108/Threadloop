import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme/app_theme.dart';
import '../models/threadloop_models.dart';

/// Tiruppur textile cluster — fallback map centre when no pins exist.
const LatLng kTiruppurCenter = LatLng(11.1085, 77.3411);

LatLng? pickupLatLng(PickupItem p) =>
    (p.lat != null && p.lng != null) ? LatLng(p.lat!, p.lng!) : null;

/// OpenStreetMap tiles (no API key required).
TileLayer threadLoopTileLayer() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.threadloop.mobile',
      maxZoom: 19,
    );

/// OSM attribution required by the tile usage policy.
Widget threadLoopAttribution() => const Positioned(
      right: 4,
      bottom: 2,
      child: IgnorePointer(
        child: Text(
          '© OpenStreetMap',
          style: TextStyle(fontSize: 9, color: Color(0xAA0F1A14)),
        ),
      ),
    );

/// Teardrop map pin with optional label (stop number) or check mark.
class MapPin extends StatelessWidget {
  const MapPin({
    super.key,
    required this.color,
    this.label,
    this.selected = false,
    this.done = false,
    this.size = 40,
  });

  final Color color;
  final String? label;
  final bool selected;
  final bool done;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Icon(
            Icons.location_on,
            size: size,
            color: color,
            shadows: const [
              Shadow(color: Color(0x55000000), blurRadius: 4),
            ],
          ),
          Positioned(
            top: size * 0.17,
            child: Container(
              width: size * 0.38,
              height: size * 0.38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ThreadLoopColors.white,
                shape: BoxShape.circle,
                border: selected
                    ? Border.all(color: kPinSelectedGreen, width: 2)
                    : null,
              ),
              child: done || selected
                  ? Icon(Icons.check, size: size * 0.28, color: color)
                  : (label != null
                      ? Text(
                          label!,
                          style: TextStyle(
                            fontSize: size * 0.22,
                            fontWeight: FontWeight.w800,
                            color: color,
                          ),
                        )
                      : null),
            ),
          ),
        ],
      ),
    );
  }
}

/// Builds a flutter_map Marker anchored at the pin tip.
Marker pinMarker({
  required LatLng point,
  required Widget pin,
  VoidCallback? onTap,
  double size = 40,
}) {
  return Marker(
    point: point,
    width: size,
    height: size,
    alignment: Alignment.topCenter,
    child: GestureDetector(onTap: onTap, child: pin),
  );
}

class LegendEntry {
  const LegendEntry(this.label, this.color);
  final String label;
  final Color color;
}

/// Material colour legend. Grey and green are reserved.
List<LegendEntry> materialLegendEntries({bool includeSelected = true}) => [
      const LegendEntry('Unsorted', kPinUnsortedGrey),
      LegendEntry(
          FabricType.cotton.label, pinColorForFabric(FabricType.cotton)),
      LegendEntry(
          FabricType.polyester.label, pinColorForFabric(FabricType.polyester)),
      LegendEntry(
          FabricType.viscose.label, pinColorForFabric(FabricType.viscose)),
      LegendEntry(FabricType.blend.label, pinColorForFabric(FabricType.blend)),
      const LegendEntry('Other sorted', kPinSortedOtherBrown),
      if (includeSelected) const LegendEntry('Selected', kPinSelectedGreen),
    ];

class MapLegend extends StatefulWidget {
  const MapLegend({super.key, required this.entries});
  final List<LegendEntry> entries;

  @override
  State<MapLegend> createState() => _MapLegendState();
}

class _MapLegendState extends State<MapLegend> {
  bool _open = true;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ThreadLoopColors.white.withOpacity(0.95),
      elevation: 3,
      borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
        onTap: () => setState(() => _open = !_open),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.palette_outlined,
                      size: 14, color: ThreadLoopColors.forest900),
                  const SizedBox(width: 4),
                  const Text(
                    'Legend',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: ThreadLoopColors.forest900,
                    ),
                  ),
                  Icon(_open ? Icons.expand_less : Icons.expand_more,
                      size: 16, color: ThreadLoopColors.muted),
                ],
              ),
              if (_open) ...[
                const SizedBox(height: 4),
                ...widget.entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: e.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(e.label,
                            style: const TextStyle(
                                fontSize: 11, color: ThreadLoopColors.ink)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Aggregated weight/amount for one material in a selection.
class MaterialTotal {
  MaterialTotal(this.label, this.color);
  final String label;
  final Color color;
  double kg = 0;
  int amountInr = 0;
  int count = 0;
}

List<MaterialTotal> materialTotals(Iterable<PickupItem> pickups) {
  final map = <String, MaterialTotal>{};
  for (final p in pickups) {
    final label = pickupMaterialLabel(p);
    final t = map.putIfAbsent(
        label, () => MaterialTotal(label, pinColorForPickup(p)));
    t.kg += p.declaredKg;
    t.amountInr += p.estInr;
    t.count += 1;
  }
  final list = map.values.toList()..sort((a, b) => b.kg.compareTo(a.kg));
  return list;
}
