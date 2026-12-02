import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

enum FabricType {
  cotton(
    id: 'cotton',
    label: 'Cotton',
    fabricClass: 'natural',
    fill: ThreadLoopColors.cottonFill,
    text: ThreadLoopColors.cottonText,
    tint: ThreadLoopColors.cottonTint,
  ),
  polyester(
    id: 'polyester',
    label: 'Polyester',
    fabricClass: 'synthetic',
    fill: ThreadLoopColors.polyesterFill,
    text: ThreadLoopColors.polyesterText,
    tint: ThreadLoopColors.polyesterTint,
  ),
  viscose(
    id: 'viscose',
    label: 'Viscose',
    fabricClass: 'natural',
    fill: ThreadLoopColors.viscoseFill,
    text: ThreadLoopColors.viscoseText,
    tint: ThreadLoopColors.viscoseTint,
  ),
  blend(
    id: 'blend',
    label: 'Cotton-poly blend',
    fabricClass: 'blend',
    fill: ThreadLoopColors.blendFill,
    text: ThreadLoopColors.blendText,
    tint: ThreadLoopColors.blendTint,
  ),
  other(
    id: 'other',
    label: 'Other / mixed',
    fabricClass: 'other',
    fill: ThreadLoopColors.otherFill,
    text: ThreadLoopColors.otherText,
    tint: ThreadLoopColors.otherTint,
  );

  const FabricType({
    required this.id,
    required this.label,
    required this.fabricClass,
    required this.fill,
    required this.text,
    required this.tint,
  });

  final String id;
  final String label;
  final String fabricClass;
  final Color fill;
  final Color text;
  final Color tint;

  bool get isNatural => fabricClass == 'natural';
}

enum WasteCategory {
  unsorted(label: 'Unsorted', rateInrPerKg: 22),
  sortedNatural(label: 'Sorted · Natural', rateInrPerKg: 40),
  sortedSynthetic(label: 'Sorted · Synthetic', rateInrPerKg: 25);

  const WasteCategory({
    required this.label,
    required this.rateInrPerKg,
  });

  final String label;
  final int rateInrPerKg;
}

/// Computes waste category per ThreadLoop Build Spec §5.1.
WasteCategory computeWasteCategory({
  required bool isSorted,
  required double aiConfidence,
  required FabricType fabric,
}) {
  if (!isSorted || aiConfidence < 0.6 || fabric == FabricType.other) {
    return WasteCategory.unsorted;
  }
  return fabric.isNatural
      ? WasteCategory.sortedNatural
      : WasteCategory.sortedSynthetic;
}

enum PickupStatus {
  booked('Booked'),
  pooled('Pooled'),
  dispatched('Dispatched'),
  collected('Collected'),
  rejected('Rejected'),
  cancelled('Cancelled');

  const PickupStatus(this.label);
  final String label;
}

class PickupItem {
  PickupItem({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    required this.address,
    required this.fabric,
    required this.declaredKg,
    required this.aiSorted,
    required this.aiConfidence,
    required this.aiReason,
    required this.category,
    required this.rateInr,
    required this.estInr,
    required this.status,
    required this.qrToken,
    required this.createdAt,
    this.lat,
    this.lng,
    this.distanceKm = 2.5,
    this.customFabricName,
    this.collectorName,
    this.collectorPhone,
    this.verifiedKg,
    this.verifiedCategory,
    this.finalInr,
    this.paymentApproved = false,
    this.verificationNote,
    this.poolId,
  });

  final String id;
  final String sellerId;
  final String sellerName;
  String address;
  FabricType fabric;
  double declaredKg;
  bool aiSorted;
  final double aiConfidence;
  final String aiReason;
  WasteCategory category;
  int rateInr;
  int estInr;
  PickupStatus status;
  final String qrToken;
  final DateTime createdAt;

  double? lat;
  double? lng;
  double distanceKm;
  String? customFabricName;
  String? collectorName;
  String? collectorPhone;
  double? verifiedKg;
  WasteCategory? verifiedCategory;
  int? finalInr;
  bool paymentApproved;
  String? verificationNote;
  String? poolId;
}

class RecyclerAccount {
  RecyclerAccount({
    required this.id,
    required this.name,
    required this.address,
    this.phone = '',
    this.products = const [],
    this.licenseNo = '',
    this.licensePdfName = '',
    this.licenseB2Key = '',
    this.licensePdfPath,
    this.verificationStatus = 'Pending',
  });

  final String id;
  final String name;
  final String address;
  final String phone;
  final List<String> products;
  final String licenseNo;
  final String licensePdfName;
  final String licenseB2Key;
  final String? licensePdfPath;
  String verificationStatus;
}

/// Map pin colour for a pickup. Grey = unsorted, green = selected (both
/// reserved); every sorted fabric gets its own distinct colour.
const Color kPinUnsortedGrey = Color(0xFF8A8F98);
const Color kPinSelectedGreen = Color(0xFF16A34A);
const Color kPinSortedOtherBrown = Color(0xFF8B5E3C);

bool pickupIsSorted(PickupItem p) => p.category != WasteCategory.unsorted;

Color pinColorForPickup(PickupItem p) {
  if (!pickupIsSorted(p)) return kPinUnsortedGrey;
  return pinColorForFabric(p.fabric);
}

Color pinColorForFabric(FabricType f) => switch (f) {
      FabricType.cotton => ThreadLoopColors.cottonFill,
      FabricType.polyester => ThreadLoopColors.polyesterFill,
      FabricType.viscose => ThreadLoopColors.viscoseFill,
      FabricType.blend => ThreadLoopColors.blendFill,
      FabricType.other => kPinSortedOtherBrown,
    };

/// Human label for the material of a pickup (respects custom fabric names).
String pickupMaterialLabel(PickupItem p) {
  if (!pickupIsSorted(p)) return 'Unsorted / mixed';
  if (p.fabric == FabricType.other && p.customFabricName != null) {
    return p.customFabricName!;
  }
  return p.fabric.label;
}

class CollectorAccount {
  CollectorAccount({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
  });

  final String id;
  final String name;
  final String phone;
  final String email;
}

enum PoolStatus {
  open('Open'),
  ready('Ready'),
  waitingForDispatch('Waiting for Dispatch'),
  dispatched('Dispatched'),
  declined('Declined'),
  delivered('Delivered');

  const PoolStatus(this.label);
  final String label;
}

class RecyclerProduct {
  RecyclerProduct({required this.name, required this.priceInr});
  String name;
  int priceInr;
}

class AdminNotificationItem {
  AdminNotificationItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.createdAt,
    this.read = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final DateTime createdAt;
  bool read;
}

class PoolItem {
  PoolItem({
    required this.id,
    required this.areaCell,
    required this.category,
    required this.pickupIds,
    required this.totalKg,
    required this.thresholdKg,
    required this.status,
    required this.qrToken,
    required this.rateInrPerKg,
    required this.targetProduct,
    this.recyclerAccepted,
    this.recyclerId,
    this.recyclerName,
    this.collectorId,
    this.collectorName,
    this.collectorPhone,
    this.totalAmountInr,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String areaCell;
  final WasteCategory category;
  final List<String> pickupIds;
  String? recyclerId;
  String? recyclerName;
  String? collectorId;
  String? collectorName;
  String? collectorPhone;
  int? totalAmountInr;
  final DateTime createdAt;
  double totalKg;
  final double thresholdKg;
  PoolStatus status;
  final String qrToken;
  int rateInrPerKg;
  String targetProduct;
  bool? recyclerAccepted;
}

class LotItem {
  LotItem({
    required this.id,
    required this.poolId,
    required this.kgReceived,
    required this.kgRemaining,
    required this.category,
    required this.targetProduct,
    required this.receivedAt,
  });

  final String id;
  final String poolId;
  final double kgReceived;
  double kgRemaining;
  final WasteCategory category;
  final String targetProduct;
  final DateTime receivedAt;
}

class OutputBatch {
  OutputBatch({
    required this.id,
    required this.inputBatchNumber,
    required this.outputBatchNumber,
    required this.itemMade,
    required this.lotId,
    required this.kgUsed,
    required this.outputType,
    required this.outputKg,
    required this.rejectKg,
    required this.rejectDestination,
    required this.createdAt,
    String? qrToken,
    this.quantityUnit = 'kg',
    this.verified = false,
    this.paymentApproved = false,
    this.collected = false,
  }) : qrToken = qrToken ?? 'TL-$outputBatchNumber';

  final String id;
  final String inputBatchNumber;
  final String outputBatchNumber;
  final String itemMade;
  final String lotId;
  final double kgUsed;
  final String outputType; // yarn | fabric | product
  final double outputKg;
  final String quantityUnit; // kg | qty
  final String qrToken;
  bool verified;
  bool paymentApproved;
  bool collected;
  final double rejectKg;
  final String rejectDestination;
  final DateTime createdAt;
}

enum DonationStatus {
  offered('Offered'),
  accepted('Accepted'),
  received('Received');

  const DonationStatus(this.label);
  final String label;
}

class DonationOffer {
  DonationOffer({
    required this.id,
    required this.donorId,
    required this.donorName,
    required this.garmentType,
    required this.sizes,
    required this.quantityPieces,
    required this.condition,
    required this.status,
    this.ngoName,
    this.receiptCode,
  });

  final String id;
  final String donorId;
  final String donorName;
  final String garmentType;
  final String sizes;
  final int quantityPieces;
  final String condition;
  DonationStatus status;
  String? ngoName;
  String? receiptCode;
}
