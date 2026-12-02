import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../features/authentication/role_selection_screen.dart';
import '../models/threadloop_models.dart';

class ThreadLoopStore extends ChangeNotifier {
  ThreadLoopStore._();
  static final ThreadLoopStore instance = ThreadLoopStore._();

  bool _firebaseReady = false;
  bool get isFirebaseReady => _firebaseReady;

  bool _demoMode = false;
  bool get isDemoMode => _demoMode;

  final List<StreamSubscription<dynamic>> _fsSubs = [];

  void _cancelFirestoreListeners() {
    for (final sub in _fsSubs) {
      sub.cancel();
    }
    _fsSubs.clear();
  }

  AppRole? _currentRole;
  AppRole? get currentRole => _currentRole;

  String _userId = '';
  String get userId => _userId;

  String _userName = 'ThreadLoop User';
  String get userName => _userName;

  String _userOrg = 'ThreadLoop Unit';
  String get userOrg => _userOrg;

  String _userEmail = '';
  String get userEmail => _userEmail;

  String _userPhone = '';
  String get userPhone => _userPhone;

  String _userAddress = '';
  String get userAddress => _userAddress;

  String _userPriorDisposal = 'burnt';
  String get userPriorDisposal => _userPriorDisposal;

  String _userBankAccount = '';
  String get userBankAccount => _userBankAccount;

  String _userIfscCode = '';
  String get userIfscCode => _userIfscCode;

  // Recycler state
  double recyclerCapacityKg = 2000;
  double recyclerFreeCapacityKg = 1450;
  double recyclerMinLotKg = 100;
  int greenScore = 75;
  String recyclerLicenseNo = 'TNPCB-TPR-2026-4412';
  String recyclerLicensePdfName = 'tnpcb_consent.pdf';
  String? recyclerLicensePdfPath;
  String recyclerLicenseB2Key = 'recyclers/demo/tnpcb_consent.pdf';
  String recyclerFactoryName = 'GreenWeave Spinning Mills';
  String recyclerFactoryAddress = '22, SIPCOT Industrial Estate, Tiruppur';
  String recyclerFactoryPhone = '+91 98422 55210';
  List<RecyclerProduct> recyclerProductsMade = [
    RecyclerProduct(name: 'Recycled Cotton Yarn', priceInr: 180),
    RecyclerProduct(name: 'Recycled Poly-Cotton Fabric', priceInr: 240),
  ];
  String recyclerVerificationStatus = 'Pending';
  final Map<WasteCategory, int> categoryRates = {
    WasteCategory.unsorted: 22,
    WasteCategory.sortedNatural: 40,
    WasteCategory.sortedSynthetic: 25,
  };
  final List<AdminNotificationItem> adminNotifications = [];

  int rateFor(WasteCategory cat) => categoryRates[cat] ?? cat.rateInrPerKg;

  void updateCategoryRate(WasteCategory cat, int newRateInr) {
    categoryRates[cat] = newRateInr;
    if (_firebaseReady && !_demoMode) {
      FirebaseFirestore.instance.collection('rates').doc(cat.name).set({
        'paisePerKg': newRateInr * 100,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    notifyListeners();
  }

  // NGO state
  String ngoNeedsSummary = 'T-shirts, Kurtis · Sizes S, M, L';
  int ngoMonthlyTarget = 300;
  int ngoServiceRadiusKm = 25;

  final List<PickupItem> pickups = [];
  final List<PoolItem> pools = [];
  final List<LotItem> lots = [];
  final List<OutputBatch> batches = [];
  final List<DonationOffer> donations = [];
  final List<CollectorAccount> collectors = [];
  final List<RecyclerAccount> recyclers = [];

  /// Demo data is seeded once and kept across role switches so the
  /// admin -> recycler -> collector flow can be walked end-to-end.
  bool _demoSeeded = false;

  Future<void> initFirebase() async {
    try {
      if (kIsWeb) {
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: 'AIzaSyBAcgAb7uZdQQmSgc71D6f5eQKvNn-aJVg',
            appId: '1:615395227042:web:ac9e21a9ab72481f44eefb',
            messagingSenderId: '615395227042',
            projectId: 'threadloop-mys',
            authDomain: 'threadloop-mys.firebaseapp.com',
            storageBucket: 'threadloop-mys.firebasestorage.app',
            measurementId: 'G-1HX152EHB1',
          ),
        );
      } else {
        await Firebase.initializeApp();
      }
      _firebaseReady = true;
    } catch (_) {
      _firebaseReady = false;
    }
    notifyListeners();
  }

  void _clearAllData() {
    _cancelFirestoreListeners();
    pickups.clear();
    pools.clear();
    lots.clear();
    batches.clear();
    donations.clear();
    collectors.clear();
    recyclers.clear();
    adminNotifications.clear();
  }

  PickupItem _demoPickup({
    required String id,
    required String seller,
    required String address,
    required FabricType fabric,
    required double kg,
    required bool sorted,
    required double lat,
    required double lng,
    required int minutesAgo,
    PickupStatus status = PickupStatus.booked,
    String? poolId,
    String? collectorName,
    String? collectorPhone,
  }) {
    final effectiveFabric = sorted ? fabric : FabricType.other;
    final category = computeWasteCategory(
      isSorted: sorted,
      aiConfidence: 0.9,
      fabric: effectiveFabric,
    );
    final rate = category.rateInrPerKg;
    return PickupItem(
      id: id,
      sellerId: 'demo-manufacturer',
      sellerName: seller,
      address: address,
      fabric: effectiveFabric,
      declaredKg: kg,
      aiSorted: sorted,
      aiConfidence: 0.9,
      aiReason: sorted ? 'Sorted lot' : 'Mixed multi-colour cut pieces.',
      category: category,
      rateInr: rate,
      estInr: (kg * rate).round(),
      status: status,
      qrToken: 'TL-$id-${id.hashCode.abs() % 9999}',
      createdAt: DateTime.now().subtract(Duration(minutes: minutesAgo)),
      lat: lat,
      lng: lng,
      poolId: poolId,
      collectorName: collectorName,
      collectorPhone: collectorPhone,
    );
  }

  void _seedDemoData() {
    _clearAllData();

    const karthik = 'Karthik M.';
    const karthikPhone = '+91 98422 11408';
    pickups.addAll([
      // Already pooled - assigned to collector Karthik.
      _demoPickup(
        id: 'PK-1041',
        seller: 'Sree Meenakshi Textile',
        address: '14, T.N.K Puram Main Rd, Tiruppur',
        fabric: FabricType.cotton,
        kg: 40,
        sorted: false,
        lat: 11.1162,
        lng: 77.348,
        minutesAgo: 600,
        status: PickupStatus.pooled,
        poolId: 'PL-501',
        collectorName: karthik,
        collectorPhone: karthikPhone,
      ),
      _demoPickup(
        id: 'PK-1043',
        seller: 'Velavan Garments',
        address: '21, Kangeyam Rd, Tiruppur',
        fabric: FabricType.polyester,
        kg: 35,
        sorted: true,
        lat: 11.0985,
        lng: 77.356,
        minutesAgo: 560,
        status: PickupStatus.pooled,
        poolId: 'PL-501',
        collectorName: karthik,
        collectorPhone: karthikPhone,
      ),
      _demoPickup(
        id: 'PK-1039',
        seller: 'Arul Knits',
        address: '5, Palladam Rd, Tiruppur',
        fabric: FabricType.cotton,
        kg: 105,
        sorted: true,
        lat: 11.089,
        lng: 77.317,
        minutesAgo: 900,
        status: PickupStatus.pooled,
        poolId: 'PL-502',
        collectorName: karthik,
        collectorPhone: karthikPhone,
      ),
      // Booked, not yet pooled - the pins the admin picks from.
      _demoPickup(
        id: 'PK-1042',
        seller: 'Kaveri Stitching Unit',
        address: '88, Avinashi Rd, Tiruppur',
        fabric: FabricType.cotton,
        kg: 35,
        sorted: true,
        lat: 11.121,
        lng: 77.339,
        minutesAgo: 240,
      ),
      _demoPickup(
        id: 'PK-1044',
        seller: 'Lakshmi Exports',
        address: '12, Kumar Nagar, Tiruppur',
        fabric: FabricType.viscose,
        kg: 28,
        sorted: true,
        lat: 11.1305,
        lng: 77.3255,
        minutesAgo: 200,
      ),
      _demoPickup(
        id: 'PK-1045',
        seller: 'Sri Ganapathy Prints',
        address: '3, College Rd, Tiruppur',
        fabric: FabricType.blend,
        kg: 52,
        sorted: true,
        lat: 11.095,
        lng: 77.333,
        minutesAgo: 180,
      ),
      _demoPickup(
        id: 'PK-1046',
        seller: 'Royal Knit Works',
        address: '41, Veerapandi Pirivu, Tiruppur',
        fabric: FabricType.other,
        kg: 60,
        sorted: false,
        lat: 11.104,
        lng: 77.365,
        minutesAgo: 150,
      ),
      _demoPickup(
        id: 'PK-1047',
        seller: 'Annai Garments',
        address: '9, Mangalam Rd, Tiruppur',
        fabric: FabricType.polyester,
        kg: 44,
        sorted: true,
        lat: 11.115,
        lng: 77.305,
        minutesAgo: 120,
      ),
      _demoPickup(
        id: 'PK-1048',
        seller: 'Vetri Fashions',
        address: '27, Dharapuram Rd, Tiruppur',
        fabric: FabricType.other,
        kg: 38,
        sorted: false,
        lat: 11.082,
        lng: 77.348,
        minutesAgo: 90,
      ),
      _demoPickup(
        id: 'PK-1049',
        seller: 'Murugan Apparels',
        address: '16, Velampalayam, Tiruppur',
        fabric: FabricType.cotton,
        kg: 30,
        sorted: true,
        lat: 11.138,
        lng: 77.352,
        minutesAgo: 30,
      ),
    ]);

    pools.addAll([
      PoolItem(
        id: 'PL-501',
        areaCell: 'T.N.K Puram · Kangeyam Rd',
        category: WasteCategory.unsorted,
        pickupIds: ['PK-1041', 'PK-1043'],
        totalKg: 75.0,
        thresholdKg: 100.0,
        status: PoolStatus.waitingForDispatch,
        qrToken: 'TL-POOL-501-F7D0',
        rateInrPerKg: 23,
        targetProduct: 'Recycled Cotton Yarn',
        recyclerAccepted: true,
        recyclerId: 'demo-recycler',
        recyclerName: 'GreenWeave Spinning Mills',
        collectorId: 'demo-collector',
        collectorName: karthik,
        collectorPhone: karthikPhone,
        totalAmountInr: 1755,
      ),
      PoolItem(
        id: 'PL-502',
        areaCell: 'Palladam Rd',
        category: WasteCategory.sortedNatural,
        pickupIds: ['PK-1039'],
        totalKg: 105.0,
        thresholdKg: 100.0,
        status: PoolStatus.ready,
        qrToken: 'TL-POOL-502-4A21',
        rateInrPerKg: 40,
        targetProduct: 'Recycled Combed Cotton Yarn',
        recyclerAccepted: null,
        recyclerId: 'demo-recycler',
        recyclerName: 'GreenWeave Spinning Mills',
        collectorId: 'demo-collector',
        collectorName: karthik,
        collectorPhone: karthikPhone,
        totalAmountInr: 4200,
      ),
    ]);

    recyclers.addAll([
      RecyclerAccount(
        id: 'demo-recycler',
        name: 'GreenWeave Spinning Mills',
        address: '22, SIPCOT Industrial Estate, Tiruppur',
        phone: '+91 98422 55210',
        products: ['Recycled Cotton Yarn', 'Recycled Poly-Cotton Fabric'],
      ),
      RecyclerAccount(
        id: 'REC-02',
        name: 'Loop Fibre Recyclers',
        address: 'SIPCOT Perundurai, Erode',
        phone: '+91 98940 33121',
        products: ['Recycled Poly Staple Fibre', 'Shoddy Blanket Yarn'],
      ),
    ]);

    lots.add(
      LotItem(
        id: 'IN-BAT-208',
        poolId: 'PL-498',
        kgReceived: 108.0,
        kgRemaining: 18.0,
        category: WasteCategory.sortedNatural,
        targetProduct: 'Recycled Cotton Yarn',
        receivedAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
    );

    batches.add(
      OutputBatch(
        id: 'OUT-BAT-904',
        inputBatchNumber: 'IN-BAT-208',
        outputBatchNumber: 'OUT-BAT-904',
        itemMade: 'Recycled Cotton Yarn',
        lotId: 'IN-BAT-208',
        kgUsed: 90.0,
        outputType: 'yarn',
        outputKg: 78.0,
        rejectKg: 12.0,
        rejectDestination: 'Authorised co-processing handler',
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
    );

    donations.add(
      DonationOffer(
        id: 'DON-301',
        donorId: 'demo-manufacturer',
        donorName: 'Sree Meenakshi Textile',
        garmentType: 'Cotton Crew-neck T-shirts (Dead Stock)',
        sizes: 'M, L (60 pcs each)',
        quantityPieces: 120,
        condition: 'New · Unsold export surplus',
        status: DonationStatus.offered,
      ),
    );

    collectors.addAll([
      CollectorAccount(
        id: 'demo-collector',
        name: 'Karthik M.',
        phone: '+91 98422 11408',
        email: 'karthik@threadloop.in',
      ),
      CollectorAccount(
        id: 'COL-02',
        name: 'Priya S.',
        phone: '+91 98431 77520',
        email: 'priya@threadloop.in',
      ),
    ]);
  }

  void enterDemoMode(AppRole role) {
    _demoMode = true;
    _currentRole = role;
    _userId = 'demo-${role.name}';
    _userName = switch (role) {
      AppRole.manufacturer => 'Meenakshi Unit',
      AppRole.recycler => 'GreenWeave Spinning',
      AppRole.ngo => 'Tiruppur Care Foundation',
      AppRole.collector => 'Karthik (Route #4)',
      AppRole.admin => 'ThreadLoop Admin',
    };
    _userOrg = _userName;
    _userEmail = '${role.name}@threadloop.demo';
    _userPhone = '+91 98422 00100';
    _userAddress = '14, T.N.K Puram Main Rd, Tiruppur';
    _userPriorDisposal = 'burnt';
    _userBankAccount = '38491020004512';
    _userIfscCode = 'CNRB0001234';
    if (!_demoSeeded) {
      _seedDemoData();
      _demoSeeded = true;
    }
    notifyListeners();
  }

  Future<void> _loadAccountDataFromFirestore(String uid, AppRole role) async {
    _clearAllData();
    _demoSeeded = false;
    if (!_firebaseReady) return;

    final db = FirebaseFirestore.instance;

    // 1. Live Category Rates
    _fsSubs.add(
      db.collection('rates').snapshots().listen((snap) {
        for (final doc in snap.docs) {
          final cat = WasteCategory.values.firstWhere(
            (c) => c.name == doc.id,
            orElse: () => WasteCategory.unsorted,
          );
          final paise = (doc.data()['paisePerKg'] as num?)?.toInt();
          if (paise != null && paise > 0) {
            categoryRates[cat] = (paise / 100).round();
          }
        }
        notifyListeners();
      }, onError: (_) {}),
    );

    // 2. Live Pickups (strictly scoped by role)
    if (role == AppRole.manufacturer ||
        role == AppRole.collector ||
        role == AppRole.admin) {
      Query<Map<String, dynamic>> pickupQuery = db.collection('pickups');
      if (role == AppRole.manufacturer) {
        pickupQuery = pickupQuery.where('sellerId', isEqualTo: uid);
      } else if (role == AppRole.collector) {
        pickupQuery = pickupQuery.where('status', whereIn: [
          'booked',
          'pooled',
          'scheduled',
          'collected',
          'dispatched',
        ]);
      }
      _fsSubs.add(
        pickupQuery.snapshots().listen((snap) {
          pickups
            ..clear()
            ..addAll(snap.docs.map((d) => _pickupFromDoc(d.id, d.data())));
          pickups.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          notifyListeners();
        }, onError: (_) {}),
      );
    }

    // 3. Live Pools (strictly scoped by role)
    if (role == AppRole.admin ||
        role == AppRole.recycler ||
        role == AppRole.collector) {
      Query<Map<String, dynamic>> poolQuery = db.collection('pools');
      if (role == AppRole.recycler) {
        poolQuery = poolQuery.where('recyclerId', isEqualTo: uid);
      } else if (role == AppRole.collector) {
        poolQuery = poolQuery.where('collectorId', isEqualTo: uid);
      }
      _fsSubs.add(
        poolQuery.snapshots().listen((snap) {
          pools
            ..clear()
            ..addAll(snap.docs.map((d) => _poolFromDoc(d.id, d.data())));
          pools.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          notifyListeners();
        }, onError: (_) {}),
      );
    }

    // 4. Live Lots (Recycler sees only own lots; Admin sees all)
    if (role == AppRole.admin || role == AppRole.recycler) {
      Query<Map<String, dynamic>> lotQuery = db.collection('lots');
      if (role == AppRole.recycler) {
        lotQuery = lotQuery.where('recyclerId', isEqualTo: uid);
      }
      _fsSubs.add(
        lotQuery.snapshots().listen((snap) {
          lots
            ..clear()
            ..addAll(snap.docs.map((d) {
              final data = d.data();
              final catName = (data['category'] as String?) ?? 'unsorted';
              final ts = data['createdAt'];
              final kg = ((data['kgReceived'] as num?) ?? 0).toDouble();
              return LotItem(
                id: d.id,
                poolId: (data['poolId'] as String?) ?? '',
                kgReceived: kg,
                kgRemaining: kg,
                category: WasteCategory.values.firstWhere(
                  (c) => c.name == catName,
                  orElse: () => WasteCategory.unsorted,
                ),
                targetProduct:
                    (data['targetProduct'] as String?) ?? 'Recycled Yarn',
                receivedAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
              );
            }));
          lots.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
          notifyListeners();
        }, onError: (_) {}),
      );
    }

    // 5. Live Output Batches (Recycler sees own; Collector & Admin see all)
    if (role == AppRole.admin ||
        role == AppRole.recycler ||
        role == AppRole.collector) {
      Query<Map<String, dynamic>> batchQuery = db.collection('batches');
      if (role == AppRole.recycler) {
        batchQuery = batchQuery.where('recyclerId', isEqualTo: uid);
      }
      _fsSubs.add(
        batchQuery.snapshots().listen((snap) {
          batches
            ..clear()
            ..addAll(snap.docs.map((d) {
              final data = d.data();
              final ts = data['createdAt'];
              final outNo = (data['outputBatchNumber'] as String?) ?? d.id;
              return OutputBatch(
                id: d.id,
                inputBatchNumber: (data['inputBatchNumber'] as String?) ?? '',
                outputBatchNumber: outNo,
                itemMade: (data['itemMade'] as String?) ?? 'Recycled Yarn',
                lotId: (data['inputBatchNumber'] as String?) ?? d.id,
                kgUsed: ((data['outputKg'] as num?) ?? 0).toDouble(),
                outputType: 'product',
                outputKg: ((data['outputKg'] as num?) ?? 0).toDouble(),
                quantityUnit: (data['quantityUnit'] as String?) ?? 'pcs',
                qrToken: (data['qrToken'] as String?) ?? 'TL-$outNo',
                verified: (data['verified'] as bool?) ?? false,
                paymentApproved: (data['paymentApproved'] as bool?) ?? false,
                collected: (data['collected'] as bool?) ?? false,
                rejectKg: 0,
                rejectDestination: 'Authorised handler',
                createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
              );
            }));
          batches.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          notifyListeners();
        }, onError: (_) {}),
      );
    }

    // 6. Admin-only live directories & notifications
    if (role == AppRole.admin) {
      _fsSubs.add(
        db
            .collection('users')
            .where('role', isEqualTo: AppRole.collector.name)
            .snapshots()
            .listen((snap) {
          collectors
            ..clear()
            ..addAll(snap.docs.map((doc) {
              final d = doc.data();
              return CollectorAccount(
                id: doc.id,
                name: (d['name'] as String?) ?? 'Collector',
                phone: (d['phone'] as String?) ?? '',
                email: (d['email'] as String?) ?? '',
              );
            }));
          notifyListeners();
        }, onError: (_) {}),
      );

      _fsSubs.add(
        db
            .collection('users')
            .where('role', isEqualTo: AppRole.recycler.name)
            .snapshots()
            .listen((snap) {
          recyclers
            ..clear()
            ..addAll(snap.docs.map((doc) {
              final d = doc.data();
              final org = (d['orgName'] as String?)?.trim() ?? '';
              final rawStatus =
                  ((d['status'] as String?) ?? 'pending').toLowerCase();
              final statusLabel = rawStatus == 'approved'
                  ? 'Approved'
                  : rawStatus == 'rejected'
                      ? 'Rejected'
                      : 'Pending';
              final prods = ((d['products'] as List?) ?? const [])
                  .map((e) => e.toString())
                  .toList();
              return RecyclerAccount(
                id: doc.id,
                name: org.isNotEmpty
                    ? org
                    : ((d['name'] as String?) ?? 'Recycler'),
                address: (d['address'] as String?) ?? '',
                phone: (d['phone'] as String?) ?? '',
                products: prods,
                licenseNo: (d['licenseNo'] as String?) ?? '',
                licensePdfName: (d['licensePdfName'] as String?) ?? '',
                licenseB2Key: (d['licenseB2Key'] as String?) ?? '',
                verificationStatus: statusLabel,
              );
            }));
          notifyListeners();
        }, onError: (_) {}),
      );

      _fsSubs.add(
        db.collection('adminNotifications').snapshots().listen((snap) {
          adminNotifications
            ..clear()
            ..addAll(snap.docs.map((doc) {
              final d = doc.data();
              final ts = d['createdAt'];
              return AdminNotificationItem(
                id: doc.id,
                title: (d['title'] as String?) ?? 'Update',
                subtitle: (d['subtitle'] as String?) ?? '',
                createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
              );
            }));
          adminNotifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          notifyListeners();
        }, onError: (_) {}),
      );
    }
    notifyListeners();
  }

  PickupItem _pickupFromDoc(String id, Map<String, dynamic> d) {
    final fabricId = (d['fabricTypeId'] as String?) ?? 'other';
    final fabric = FabricType.values.firstWhere(
      (f) => f.id == fabricId,
      orElse: () => FabricType.other,
    );
    final catName = (d['category'] as String?) ?? 'unsorted';
    final category = WasteCategory.values.firstWhere(
      (c) => c.name == catName,
      orElse: () => WasteCategory.unsorted,
    );
    final statusName = (d['status'] as String?) ?? 'booked';
    final status = PickupStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => PickupStatus.booked,
    );
    final ts = d['createdAt'];
    final createdAt = ts is Timestamp ? ts.toDate() : DateTime.now();

    final vCatName = d['verifiedCategory'] as String?;
    final vCat = vCatName == null
        ? null
        : WasteCategory.values.firstWhere(
            (c) => c.name == vCatName,
            orElse: () => WasteCategory.unsorted,
          );

    return PickupItem(
      id: id,
      sellerId: (d['sellerId'] as String?) ?? '',
      sellerName: (d['sellerName'] as String?) ?? 'Garment Unit',
      address: (d['address'] as String?) ?? '',
      fabric: fabric,
      declaredKg: ((d['declaredKg'] as num?) ?? 0).toDouble(),
      aiSorted: (d['aiSorted'] as bool?) ?? false,
      aiConfidence: ((d['aiConfidence'] as num?) ?? 0.9).toDouble(),
      aiReason: (d['aiReason'] as String?) ?? '',
      category: category,
      rateInr: (((d['ratePaise'] as num?) ?? 2200) / 100).round(),
      estInr: (((d['estPaise'] as num?) ?? 0) / 100).round(),
      status: status,
      qrToken: (d['qrToken'] as String?) ?? 'TL-$id',
      createdAt: createdAt,
      lat: (d['lat'] as num?)?.toDouble(),
      lng: (d['lng'] as num?)?.toDouble(),
      customFabricName: d['customFabricName'] as String?,
      collectorName: d['collectorName'] as String?,
      collectorPhone: d['collectorPhone'] as String?,
      verifiedKg: (d['verifiedKg'] as num?)?.toDouble(),
      verifiedCategory: vCat,
      finalInr: d['finalPaise'] != null
          ? (((d['finalPaise'] as num)) / 100).round()
          : null,
      verificationNote: d['verificationNote'] as String?,
      paymentApproved: (d['paymentApproved'] as bool?) ?? false,
      poolId: d['poolId'] as String?,
    );
  }

  PoolItem _poolFromDoc(String id, Map<String, dynamic> d) {
    final catName = (d['category'] as String?) ?? 'unsorted';
    final statusName = (d['status'] as String?) ?? 'ready';
    final ts = d['createdAt'];
    return PoolItem(
      id: id,
      areaCell: (d['areaCell'] as String?) ?? '',
      category: WasteCategory.values.firstWhere(
        (c) => c.name == catName,
        orElse: () => WasteCategory.unsorted,
      ),
      pickupIds: ((d['pickupIds'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      totalKg: ((d['totalKg'] as num?) ?? 0).toDouble(),
      thresholdKg: ((d['thresholdKg'] as num?) ?? 100).toDouble(),
      status: PoolStatus.values.firstWhere(
        (s) => s.name == statusName,
        orElse: () => PoolStatus.ready,
      ),
      qrToken: (d['qrToken'] as String?) ?? 'TL-POOL-$id',
      rateInrPerKg: ((d['rateInrPerKg'] as num?) ?? 25).toInt(),
      targetProduct: (d['targetProduct'] as String?) ?? '',
      recyclerAccepted: d['recyclerAccepted'] as bool?,
      recyclerId: d['recyclerId'] as String?,
      recyclerName: d['recyclerName'] as String?,
      collectorId: d['collectorId'] as String?,
      collectorName: d['collectorName'] as String?,
      collectorPhone: d['collectorPhone'] as String?,
      totalAmountInr: d['totalAmountPaise'] != null
          ? ((d['totalAmountPaise'] as num) / 100).round()
          : null,
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }

  DonationOffer _donationFromDoc(String id, Map<String, dynamic> d) {
    final statusName = (d['status'] as String?) ?? 'offered';
    final status = DonationStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => DonationStatus.offered,
    );
    return DonationOffer(
      id: id,
      donorId: (d['donorId'] as String?) ?? '',
      donorName: (d['donorName'] as String?) ?? 'Garment Unit',
      garmentType: (d['garmentType'] as String?) ?? '',
      sizes: (d['sizes'] as String?) ?? '',
      quantityPieces: ((d['quantityPieces'] as num?) ?? 0).toInt(),
      condition: (d['condition'] as String?) ?? '',
      status: status,
      ngoName: d['ngoName'] as String?,
      receiptCode: d['receiptCode'] as String?,
    );
  }

  Future<String?> signInWithEmail({
    required String email,
    required String password,
    required AppRole role,
  }) async {
    if (role == AppRole.admin) {
      if (email.trim().toLowerCase() == 'test@gmail.com' &&
          password == '123456') {
        String adminUid = 'admin-fixed';
        if (_firebaseReady) {
          try {
            final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
              email: 'test@gmail.com',
              password: password,
            );
            adminUid = cred.user?.uid ?? adminUid;
          } on FirebaseAuthException catch (e) {
            if (e.code == 'user-not-found' ||
                e.code == 'invalid-credential' ||
                e.code == 'INVALID_LOGIN_CREDENTIALS') {
              try {
                final created = await FirebaseAuth.instance
                    .createUserWithEmailAndPassword(
                  email: 'test@gmail.com',
                  password: password,
                );
                adminUid = created.user?.uid ?? adminUid;
              } catch (_) {}
            }
          } catch (_) {}
          try {
            await FirebaseFirestore.instance
                .collection('users')
                .doc(adminUid)
                .set({
              'role': AppRole.admin.name,
              'name': 'ThreadLoop Admin',
              'orgName': 'ThreadLoop Operations',
              'email': 'test@gmail.com',
              'status': 'approved',
            }, SetOptions(merge: true));
          } catch (_) {}
        }
        _demoMode = false;
        _currentRole = AppRole.admin;
        _userId = adminUid;
        _userName = 'ThreadLoop Admin';
        _userOrg = 'ThreadLoop Operations';
        _userEmail = 'test@gmail.com';
        await _loadAccountDataFromFirestore(adminUid, AppRole.admin);
        notifyListeners();
        return null;
      }
      return 'Invalid admin email or password.';
    }
    if (!_firebaseReady) {
      return 'Firebase is not connected yet. Use Bypass below.';
    }
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = cred.user?.uid;
      if (uid == null) return 'Sign in failed.';
      _userId = uid;
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final data = doc.data();
      if (data != null) {
        _userName = (data['name'] as String?) ?? email;
        _userOrg = (data['orgName'] as String?) ?? _userName;
        _userEmail = (data['email'] as String?) ?? email;
        _userPhone = (data['phone'] as String?) ?? '';
        _userAddress = (data['address'] as String?) ?? '';
        _userPriorDisposal = (data['priorDisposal'] as String?) ?? 'burnt';
        _userBankAccount = (data['bankAccount'] as String?) ?? '';
        _userIfscCode = (data['ifscCode'] as String?) ?? '';
      } else {
        _userName = email;
        _userOrg = email;
        _userEmail = email;
      }
      _demoMode = false;
      _currentRole = role;
      await _loadAccountDataFromFirestore(uid, role);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Authentication failed.';
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> registerWithEmail({
    required String email,
    required String password,
    required String name,
    required String phone,
    required String orgName,
    required String address,
    required AppRole role,
    String? priorDisposal,
    String? bankAccount,
    String? ifscCode,
    String? licenseNo,
    String? licensePdfName,
    String? licensePdfPath,
    String? licenseB2Key,
    List<RecyclerProduct>? productsMade,
  }) async {
    if (!_firebaseReady) {
      return 'Firebase is not connected yet. Use Bypass below.';
    }
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = cred.user?.uid;
      if (uid == null) return 'Registration failed.';
      _userId = uid;
      final db = FirebaseFirestore.instance;
      await db.collection('users').doc(uid).set({
        'role': role.name,
        'name': name.trim(),
        'phone': phone.trim(),
        'email': email.trim(),
        'orgName': orgName.trim(),
        'address': address.trim(),
        if (priorDisposal != null) 'priorDisposal': priorDisposal,
        if (bankAccount != null && bankAccount.trim().isNotEmpty)
          'bankAccount': bankAccount.trim(),
        if (ifscCode != null && ifscCode.trim().isNotEmpty)
          'ifscCode': ifscCode.trim().toUpperCase(),
        if (licenseNo != null) 'licenseNo': licenseNo.trim(),
        if (licensePdfName != null) 'licensePdfName': licensePdfName,
        if (licenseB2Key != null) 'licenseB2Key': licenseB2Key,
        if (role == AppRole.recycler && productsMade != null)
          'products': productsMade
              .where((e) => e.name.trim().isNotEmpty)
              .map((e) => '${e.name.trim()} (₹${e.priceInr})')
              .toList(),
        'status': (role == AppRole.recycler || role == AppRole.ngo)
            ? 'pending'
            : 'approved',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (role == AppRole.recycler) {
        final cleanProducts = (productsMade ?? [])
            .where((e) => e.name.trim().isNotEmpty)
            .toList();
        recyclerLicenseNo = (licenseNo ?? '').trim();
        recyclerLicensePdfName = licensePdfName ?? '';
        recyclerLicensePdfPath = licensePdfPath;
        recyclerLicenseB2Key = licenseB2Key ?? '';
        recyclerProductsMade = cleanProducts.isEmpty
            ? [RecyclerProduct(name: 'Recycled Yarn', priceInr: 180)]
            : cleanProducts;
        recyclerVerificationStatus = 'Pending';

        await db.collection('recyclerProfiles').doc(uid).set({
          'licenseNo': recyclerLicenseNo,
          'licensePdfName': recyclerLicensePdfName,
          'licenseB2Key': recyclerLicenseB2Key,
          'productsMade': recyclerProductsMade
              .map((p) => {'name': p.name, 'priceInr': p.priceInr})
              .toList(),
          'capacityKgPerMonth': recyclerCapacityKg,
          'freeCapacityKg': recyclerFreeCapacityKg,
          'minLotKg': recyclerMinLotKg,
          'greenScore': greenScore,
          'verificationStatus': 'pending',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      _demoMode = false;
      _currentRole = role;
      _userName = name.trim();
      _userOrg = orgName.trim().isEmpty ? _userName : orgName.trim();
      _userEmail = email.trim();
      _userPhone = phone.trim();
      _userAddress = address.trim();
      if (priorDisposal != null) _userPriorDisposal = priorDisposal;
      _userBankAccount = (bankAccount ?? '').trim();
      _userIfscCode = (ifscCode ?? '').trim().toUpperCase();
      await _loadAccountDataFromFirestore(uid, role);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Registration failed.';
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> signInWithGoogle({
    required AppRole role,
  }) async {
    if (!_firebaseReady) {
      return 'Firebase is not connected yet. Use Bypass below.';
    }
    try {
      final UserCredential userCred;
      if (kIsWeb) {
        userCred = await FirebaseAuth.instance.signInWithPopup(
          GoogleAuthProvider(),
        );
      } else {
        final googleUser = await GoogleSignIn().signIn();
        if (googleUser == null) {
          return 'Google sign-in cancelled.';
        }
        final googleAuth = await googleUser.authentication;
        final cred = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        userCred = await FirebaseAuth.instance.signInWithCredential(cred);
      }
      final user = userCred.user;
      if (user == null) return 'Google sign-in failed.';
      _userId = user.uid;

      final docRef =
          FirebaseFirestore.instance.collection('users').doc(user.uid);
      final doc = await docRef.get();
      if (!doc.exists) {
        await docRef.set({
          'role': role.name,
          'name': user.displayName ?? user.email ?? 'ThreadLoop User',
          'email': user.email ?? '',
          'orgName': user.displayName ?? '',
          'status': (role == AppRole.recycler || role == AppRole.ngo)
              ? 'pending'
              : 'approved',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      _userName = user.displayName ?? user.email ?? 'ThreadLoop User';
      _userOrg = (doc.data()?['orgName'] as String?)?.trim().isNotEmpty == true
          ? doc.data()!['orgName'] as String
          : _userName;
      _userEmail = user.email ?? '';
      _userPhone = (doc.data()?['phone'] as String?) ?? '';
      _userAddress = (doc.data()?['address'] as String?) ?? '';
      _userPriorDisposal = (doc.data()?['priorDisposal'] as String?) ?? 'burnt';

      _demoMode = false;
      _currentRole = role;
      await _loadAccountDataFromFirestore(user.uid, role);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Google sign-in failed.';
    } catch (e) {
      return 'Google sign-in error: $e';
    }
  }

  Future<void> signOut() async {
    if (_firebaseReady) {
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
    }
    // Keep demo data alive across role switches; real accounts are cleared.
    if (!_demoMode) _clearAllData();
    _currentRole = null;
    _userId = '';
    notifyListeners();
  }

  // ---- Manufacturer Actions ----
  Future<void> updateManufacturerProfile({
    required String name,
    required String phone,
    required String orgName,
    required String address,
    required String priorDisposal,
    required String bankAccount,
    required String ifscCode,
  }) async {
    _userName = name.trim();
    _userPhone = phone.trim();
    _userOrg = orgName.trim().isEmpty ? _userName : orgName.trim();
    _userAddress = address.trim();
    _userPriorDisposal = priorDisposal;
    _userBankAccount = bankAccount.trim();
    _userIfscCode = ifscCode.trim().toUpperCase();

    if (_firebaseReady && !_demoMode && _userId.isNotEmpty) {
      await FirebaseFirestore.instance.collection('users').doc(_userId).set({
        'name': _userName,
        'phone': _userPhone,
        'orgName': _userOrg,
        'address': _userAddress,
        'priorDisposal': _userPriorDisposal,
        'bankAccount': _userBankAccount,
        'ifscCode': _userIfscCode,
      }, SetOptions(merge: true));
    }
    notifyListeners();
  }

  PickupItem bookPickup({
    required FabricType fabric,
    required double declaredKg,
    required bool aiSorted,
    required double aiConfidence,
    required String aiReason,
    required String address,
    String? customFabricName,
    double? lat,
    double? lng,
  }) {
    final effectiveFabric = aiSorted ? fabric : FabricType.other;
    final category = computeWasteCategory(
      isSorted: aiSorted,
      aiConfidence: aiConfidence,
      fabric: effectiveFabric,
    );
    final rate = category.rateInrPerKg;
    final estInr = (declaredKg * rate).round();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final id = 'PK-${nowMs % 100000}';
    final qrToken = 'TL-$id-${nowMs % 9999}';

    final item = PickupItem(
      id: id,
      sellerId: _userId,
      sellerName: _userOrg,
      address: address,
      fabric: effectiveFabric,
      declaredKg: declaredKg,
      aiSorted: aiSorted,
      aiConfidence: aiConfidence,
      aiReason: aiReason,
      category: category,
      rateInr: rate,
      estInr: estInr,
      status: PickupStatus.booked,
      qrToken: qrToken,
      createdAt: DateTime.now(),
      lat: lat,
      lng: lng,
      customFabricName: customFabricName?.trim().isEmpty == true
          ? null
          : customFabricName?.trim(),
    );
    pickups.insert(0, item);

    if (_firebaseReady && !_demoMode && _userId.isNotEmpty) {
      FirebaseFirestore.instance.collection('pickups').doc(id).set({
        'sellerId': _userId,
        'sellerName': item.sellerName,
        'address': address,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        'fabricTypeId': effectiveFabric.id,
        if (item.customFabricName != null)
          'customFabricName': item.customFabricName,
        'declaredKg': declaredKg,
        'aiSorted': aiSorted,
        'aiConfidence': aiConfidence,
        'aiReason': aiReason,
        'category': category.name,
        'ratePaise': rate * 100,
        'estPaise': estInr * 100,
        'status': PickupStatus.booked.name,
        'qrToken': qrToken,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    notifyListeners();
    return item;
  }

  void updatePickup({
    required PickupItem pickup,
    required FabricType fabric,
    required double declaredKg,
    required bool aiSorted,
    required String address,
    String? customFabricName,
    double? lat,
    double? lng,
  }) {
    if (pickup.status != PickupStatus.booked) return;

    final effectiveFabric = aiSorted ? fabric : FabricType.other;
    final category = computeWasteCategory(
      isSorted: aiSorted,
      aiConfidence: pickup.aiConfidence,
      fabric: effectiveFabric,
    );
    final rate = category.rateInrPerKg;
    final estInr = (declaredKg * rate).round();

    pickup.aiSorted = aiSorted;
    pickup.fabric = effectiveFabric;
    pickup.customFabricName = (aiSorted &&
            effectiveFabric == FabricType.other &&
            customFabricName?.trim().isNotEmpty == true)
        ? customFabricName!.trim()
        : null;
    pickup.declaredKg = declaredKg;
    pickup.address = address;
    if (lat != null) pickup.lat = lat;
    if (lng != null) pickup.lng = lng;
    pickup.category = category;
    pickup.rateInr = rate;
    pickup.estInr = estInr;

    if (_firebaseReady && !_demoMode && _userId.isNotEmpty) {
      FirebaseFirestore.instance.collection('pickups').doc(pickup.id).update({
        'fabricTypeId': effectiveFabric.id,
        'customFabricName': pickup.customFabricName,
        'declaredKg': declaredKg,
        'aiSorted': aiSorted,
        'address': address,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        'category': category.name,
        'ratePaise': rate * 100,
        'estPaise': estInr * 100,
      });
    }
    notifyListeners();
  }

  void cancelPickup(PickupItem pickup) {
    if (pickup.status == PickupStatus.dispatched ||
        pickup.status == PickupStatus.rejected) {
      return;
    }
    pickup.status = PickupStatus.cancelled;
    if (_firebaseReady && !_demoMode && _userId.isNotEmpty) {
      FirebaseFirestore.instance
          .collection('pickups')
          .doc(pickup.id)
          .update({'status': PickupStatus.cancelled.name});
    }
    notifyListeners();
  }

  void createDonation({
    required String garmentType,
    required String sizes,
    required int quantityPieces,
    required String condition,
  }) {
    final id = 'DON-${DateTime.now().millisecondsSinceEpoch % 100000}';
    donations.insert(
      0,
      DonationOffer(
        id: id,
        donorId: _userId,
        donorName: _userOrg,
        garmentType: garmentType,
        sizes: sizes,
        quantityPieces: quantityPieces,
        condition: condition,
        status: DonationStatus.offered,
      ),
    );
    if (_firebaseReady && !_demoMode && _userId.isNotEmpty) {
      FirebaseFirestore.instance.collection('donations').doc(id).set({
        'donorId': _userId,
        'donorName': _userOrg,
        'garmentType': garmentType,
        'sizes': sizes,
        'quantityPieces': quantityPieces,
        'condition': condition,
        'status': DonationStatus.offered.name,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    notifyListeners();
  }

  // ---- Collector Actions ----
  void verifyPickupDetails({
    required PickupItem pickup,
    required double verifiedKg,
    required bool isSorted,
    String? note,
  }) {
    final verifiedCategory =
        !isSorted ? WasteCategory.unsorted : pickup.category;
    final finalInr = (verifiedKg * verifiedCategory.rateInrPerKg).round();

    pickup.verifiedKg = verifiedKg;
    pickup.verifiedCategory = verifiedCategory;
    pickup.finalInr = finalInr;
    pickup.verificationNote = note;

    if (_firebaseReady && !_demoMode) {
      FirebaseFirestore.instance.collection('pickups').doc(pickup.id).update({
        'verifiedKg': verifiedKg,
        'verifiedCategory': verifiedCategory.name,
        'finalPaise': finalInr * 100,
        if (note != null && note.isNotEmpty) 'verificationNote': note,
      });
    }
    notifyListeners();
  }

  void approvePickupPayment(PickupItem pickup) {
    pickup.paymentApproved = true;
    if (_firebaseReady && !_demoMode) {
      FirebaseFirestore.instance.collection('pickups').doc(pickup.id).update({
        'paymentApproved': true,
      });
    }
    notifyListeners();
  }

  void collectPickup(PickupItem pickup) {
    pickup.status = PickupStatus.collected;

    _dispatchPoolsIfComplete();

    if (_firebaseReady && !_demoMode) {
      FirebaseFirestore.instance.collection('pickups').doc(pickup.id).update({
        'status': PickupStatus.collected.name,
      });
    }
    notifyListeners();
  }

  /// A pool moves to Dispatched (Receive Lot at recycler) once every one of
  /// its stops is collected or rejected.
  void _dispatchPoolsIfComplete() {
    for (final pool in pools) {
      if (pool.status != PoolStatus.waitingForDispatch) continue;
      final members =
          pickups.where((p) => pool.pickupIds.contains(p.id)).toList();
      final active =
          members.where((p) => p.status != PickupStatus.rejected).toList();
      final done = members.isNotEmpty &&
          active.every((p) => p.status == PickupStatus.collected);
      if (!done) continue;
      pool.status = PoolStatus.dispatched;
      if (_firebaseReady && !_demoMode) {
        FirebaseFirestore.instance.collection('pools').doc(pool.id).set({
          'status': PoolStatus.dispatched.name,
        }, SetOptions(merge: true));
      }
    }
  }

  /// Pools assigned to the signed-in collector that have been accepted by the recycler.
  List<PoolItem> get myCollectorPools {
    return pools
        .where((pool) =>
            pool.collectorId == _userId &&
            pool.status != PoolStatus.ready &&
            pool.status != PoolStatus.declined)
        .toList();
  }

  /// Manufacturer stops the signed-in collector must visit for their pools.
  List<PickupItem> get myCollectorStops {
    final ids = myCollectorPools.expand((p) => p.pickupIds).toSet();
    return pickups.where((p) => ids.contains(p.id)).toList();
  }

  /// Booked pickups that are not yet in any pool - candidates for pooling.
  List<PickupItem> get poolablePickups => pickups
      .where((p) => p.status == PickupStatus.booked && p.poolId == null)
      .toList();

  void rejectPickup({
    required PickupItem pickup,
    required String reason,
  }) {
    pickup.status = PickupStatus.rejected;
    pickup.verificationNote = reason;
    if (_firebaseReady && !_demoMode) {
      FirebaseFirestore.instance.collection('pickups').doc(pickup.id).update({
        'status': PickupStatus.rejected.name,
        'verificationNote': reason,
      });
    }
    _dispatchPoolsIfComplete();
    notifyListeners();
  }

  // ---- Admin Collector Creation ----
  Future<String?> createCollectorAccount({
    required String name,
    required String phone,
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();
    final cleanName = name.trim();
    final cleanPhone = phone.trim();
    String uid = 'COL-${DateTime.now().millisecondsSinceEpoch % 10000}';

    if (_firebaseReady && !_demoMode) {
      FirebaseApp? helperApp;
      try {
        helperApp = await Firebase.initializeApp(
          name: 'adminCollectorHelper',
          options: Firebase.app().options,
        );
        final helperAuth = FirebaseAuth.instanceFor(app: helperApp);
        final cred = await helperAuth.createUserWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );
        uid = cred.user?.uid ?? uid;
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'role': AppRole.collector.name,
          'name': cleanName,
          'phone': cleanPhone,
          'email': cleanEmail,
          'orgName': 'Field Collector',
          'status': 'approved',
          'createdAt': FieldValue.serverTimestamp(),
        });
      } on FirebaseAuthException catch (e) {
        return e.message ?? 'Could not create collector account.';
      } catch (e) {
        return e.toString();
      } finally {
        if (helperApp != null) {
          await helperApp.delete();
        }
      }
    }

    collectors.insert(
      0,
      CollectorAccount(
        id: uid,
        name: cleanName,
        phone: cleanPhone,
        email: cleanEmail,
      ),
    );
    notifyListeners();
    return null;
  }

  // ---- Recycler Actions ----
  Future<void> updateRecyclerProfile({
    required String name,
    required String phone,
    required String orgName,
    required String address,
    required String bankAccount,
    required String ifscCode,
    required String licenseNo,
    required String licensePdfName,
    String? licensePdfPath,
    required String licenseB2Key,
    required List<RecyclerProduct> productsMade,
    required double capacityKg,
    required double minLotKg,
  }) async {
    _userName = name.trim();
    _userPhone = phone.trim();
    _userOrg = orgName.trim().isEmpty ? _userName : orgName.trim();
    _userAddress = address.trim();
    _userBankAccount = bankAccount.trim();
    _userIfscCode = ifscCode.trim().toUpperCase();
    recyclerLicenseNo = licenseNo.trim();
    recyclerLicensePdfName = licensePdfName;
    if (licensePdfPath != null) recyclerLicensePdfPath = licensePdfPath;
    recyclerLicenseB2Key = licenseB2Key;
    recyclerProductsMade =
        productsMade.where((e) => e.name.trim().isNotEmpty).toList();
    recyclerCapacityKg = capacityKg;
    recyclerMinLotKg = minLotKg;

    if (_firebaseReady && !_demoMode && _userId.isNotEmpty) {
      final db = FirebaseFirestore.instance;
      await db.collection('users').doc(_userId).set({
        'name': _userName,
        'phone': _userPhone,
        'orgName': _userOrg,
        'address': _userAddress,
        'bankAccount': _userBankAccount,
        'ifscCode': _userIfscCode,
        'licenseNo': recyclerLicenseNo,
        'licenseB2Key': recyclerLicenseB2Key,
      }, SetOptions(merge: true));
      await db.collection('recyclerProfiles').doc(_userId).set({
        'licenseNo': recyclerLicenseNo,
        'licensePdfName': recyclerLicensePdfName,
        'licenseB2Key': recyclerLicenseB2Key,
        'productsMade': recyclerProductsMade
            .map((p) => {'name': p.name.trim(), 'priceInr': p.priceInr})
            .toList(),
        'capacityKgPerMonth': recyclerCapacityKg,
        'minLotKg': recyclerMinLotKg,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    notifyListeners();
  }

  void respondToPool(PoolItem pool, bool accept) {
    pool.recyclerAccepted = accept;
    if (accept) {
      pool.status = PoolStatus.waitingForDispatch;
      recyclerFreeCapacityKg =
          (recyclerFreeCapacityKg - pool.totalKg).clamp(0, recyclerCapacityKg);
      for (final pickupId in pool.pickupIds) {
        for (final p in pickups.where((x) => x.id == pickupId)) {
          if (p.status == PickupStatus.pooled) {
            p.status = PickupStatus.dispatched;
          }
        }
        if (_firebaseReady && !_demoMode) {
          FirebaseFirestore.instance
              .collection('pickups')
              .doc(pickupId)
              .update({'status': PickupStatus.dispatched.name});
        }
      }
      _pushAdminNotification(
        'Pool ${pool.id} Accepted by Recycler',
        'Pickup QRs active · Waiting for collector scan & dispatch.',
      );
      _dispatchPoolsIfComplete();
    } else {
      pool.status = PoolStatus.declined;
      // Release the pins so the admin can re-pool them.
      for (final pickupId in pool.pickupIds) {
        for (final p in pickups.where((x) => x.id == pickupId)) {
          if (p.status == PickupStatus.pooled) {
            p.status = PickupStatus.booked;
            p.poolId = null;
            p.collectorName = null;
            p.collectorPhone = null;
          }
        }
        if (_firebaseReady && !_demoMode) {
          FirebaseFirestore.instance.collection('pickups').doc(pickupId).update({
            'status': PickupStatus.booked.name,
            'poolId': FieldValue.delete(),
            'collectorName': FieldValue.delete(),
            'collectorPhone': FieldValue.delete(),
          });
        }
      }
      _pushAdminNotification(
        'Pool ${pool.id} Declined',
        '${pool.areaCell} · Needs reassignment.',
      );
    }
    if (_firebaseReady && !_demoMode) {
      FirebaseFirestore.instance.collection('pools').doc(pool.id).set({
        'status': pool.status.name,
        'recyclerAccepted': accept,
      }, SetOptions(merge: true));
    }
    notifyListeners();
  }

  LotItem receivePoolAtGate(PoolItem pool, double kgReceived) {
    pool.status = PoolStatus.delivered;
    final id = 'IN-BAT-${209 + lots.length}';
    final lot = LotItem(
      id: id,
      poolId: pool.id,
      kgReceived: kgReceived,
      kgRemaining: kgReceived,
      category: pool.category,
      targetProduct: pool.targetProduct,
      receivedAt: DateTime.now(),
    );
    lots.insert(0, lot);
    _pushAdminNotification(
      'Input Batch $id Received',
      'From ${pool.id} · ${kgReceived.toStringAsFixed(1)} kg · ${pool.targetProduct}',
    );
    if (_firebaseReady && !_demoMode) {
      FirebaseFirestore.instance.collection('pools').doc(pool.id).set({
        'status': PoolStatus.delivered.name,
      }, SetOptions(merge: true));
      FirebaseFirestore.instance.collection('lots').doc(id).set({
        'poolId': pool.id,
        'recyclerId': _userId,
        'kgReceived': kgReceived,
        'targetProduct': pool.targetProduct,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    notifyListeners();
    return lot;
  }

  /// Resolves the Admin-selected itemMade for a given input batch/lot number.
  String itemMadeForInputBatch(String inputBatchNumber) {
    final clean = inputBatchNumber.trim().toUpperCase();
    for (final lot in lots) {
      if (lot.id.toUpperCase() == clean || lot.poolId.toUpperCase() == clean) {
        return lot.targetProduct;
      }
    }
    for (final pool in pools) {
      if (pool.id.toUpperCase() == clean) {
        return pool.targetProduct;
      }
    }
    if (pools.isNotEmpty) {
      return pools.first.targetProduct;
    }
    return recyclerProductsMade.isNotEmpty
        ? recyclerProductsMade.first.name
        : 'Recycled Cotton Yarn';
  }

  OutputBatch generateOutputBatch({
    required String inputBatchNumber,
    required String itemMade,
    required double quantityGenerated,
    String quantityUnit = 'kg',
  }) {
    final numSuffix = 905 + batches.length;
    final outNo = 'OUT-BAT-$numSuffix';
    final unitSuffix = quantityUnit == 'kg' ? 'kg' : 'pcs';
    final batch = OutputBatch(
      id: outNo,
      inputBatchNumber: inputBatchNumber.trim(),
      outputBatchNumber: outNo,
      itemMade: itemMade,
      lotId: inputBatchNumber.trim(),
      kgUsed: quantityGenerated,
      outputType: 'product',
      outputKg: quantityGenerated,
      quantityUnit: quantityUnit,
      rejectKg: 0,
      rejectDestination: 'Authorised handler',
      createdAt: DateTime.now(),
    );
    batches.insert(0, batch);
    _pushAdminNotification(
      'Output Batch $outNo Generated',
      'Input: ${batch.inputBatchNumber} · $itemMade · ${quantityGenerated.toStringAsFixed(1)} $unitSuffix',
    );
    if (_firebaseReady && !_demoMode) {
      FirebaseFirestore.instance.collection('batches').doc(batch.id).set({
        'recyclerId': _userId,
        'inputBatchNumber': batch.inputBatchNumber,
        'outputBatchNumber': batch.outputBatchNumber,
        'itemMade': batch.itemMade,
        'outputKg': quantityGenerated,
        'quantityUnit': quantityUnit,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    notifyListeners();
    return batch;
  }

  void verifyOutputBatch(OutputBatch batch) {
    batch.verified = true;
    notifyListeners();
  }

  void approveOutputBatchPayment(OutputBatch batch) {
    batch.paymentApproved = true;
    notifyListeners();
  }

  void markBatchCollected(OutputBatch batch) {
    batch.collected = true;
    _pushAdminNotification(
      'Output Batch ${batch.outputBatchNumber} Collected',
      '${batch.itemMade} collected by field collector.',
    );
    if (_firebaseReady && !_demoMode) {
      FirebaseFirestore.instance.collection('batches').doc(batch.id).set({
        'collected': true,
      }, SetOptions(merge: true));
    }
    notifyListeners();
  }

  void removeCollector(CollectorAccount collector) {
    collectors.removeWhere((c) => c.id == collector.id);
    if (_firebaseReady && !_demoMode) {
      FirebaseFirestore.instance.collection('users').doc(collector.id).delete();
    }
    notifyListeners();
  }

  void _pushAdminNotification(String title, String subtitle) {
    final id = 'NTF-${DateTime.now().millisecondsSinceEpoch % 100000}';
    final item = AdminNotificationItem(
      id: id,
      title: title,
      subtitle: subtitle,
      createdAt: DateTime.now(),
    );
    adminNotifications.insert(0, item);
    if (_firebaseReady && !_demoMode) {
      FirebaseFirestore.instance.collection('adminNotifications').doc(id).set({
        'title': title,
        'subtitle': subtitle,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  void deleteAdminNotification(AdminNotificationItem item) {
    adminNotifications.removeWhere((n) => n.id == item.id);
    if (_firebaseReady && !_demoMode) {
      FirebaseFirestore.instance
          .collection('adminNotifications')
          .doc(item.id)
          .delete();
    }
    notifyListeners();
  }

  void clearAdminNotifications() {
    final existing = List<AdminNotificationItem>.from(adminNotifications);
    adminNotifications.clear();
    if (_firebaseReady && !_demoMode) {
      for (final n in existing) {
        FirebaseFirestore.instance
            .collection('adminNotifications')
            .doc(n.id)
            .delete();
      }
    }
    notifyListeners();
  }

  PoolItem createPoolByAdmin({
    required String areaCell,
    required WasteCategory category,
    required double totalKg,
    required double thresholdKg,
    required int rateInrPerKg,
    required String targetProduct,
  }) {
    final id = 'PL-${503 + pools.length}';
    final pool = PoolItem(
      id: id,
      areaCell: areaCell.trim(),
      category: category,
      pickupIds: const [],
      totalKg: totalKg,
      thresholdKg: thresholdKg,
      status: PoolStatus.ready,
      qrToken: 'TL-POOL-$id',
      rateInrPerKg: rateInrPerKg,
      targetProduct: targetProduct.trim(),
      recyclerAccepted: null,
    );
    pools.insert(0, pool);
    if (_firebaseReady && !_demoMode) {
      FirebaseFirestore.instance.collection('pools').doc(id).set({
        'areaCell': pool.areaCell,
        'category': category.name,
        'totalKg': totalKg,
        'thresholdKg': thresholdKg,
        'rateInrPerKg': rateInrPerKg,
        'targetProduct': pool.targetProduct,
        'status': PoolStatus.ready.name,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    notifyListeners();
    return pool;
  }

  /// Creates a pool from the pins the admin selected on the map, assigns the
  /// recycler (who must confirm) and the field collector.
  PoolItem createPoolFromPickups({
    required List<PickupItem> selected,
    required RecyclerAccount recycler,
    required CollectorAccount collector,
    required String targetProduct,
  }) {
    final totalKg = selected.fold<double>(0, (s, p) => s + p.declaredKg);
    final totalInr = selected.fold<int>(0, (s, p) => s + p.estInr);
    final cats = selected.map((p) => p.category).toSet();
    final category = cats.length == 1 ? cats.first : WasteCategory.unsorted;
    final rate = totalKg > 0 ? (totalInr / totalKg).round() : 0;

    final localities = <String>[];
    for (final p in selected) {
      final parts = p.address.split(',').map((e) => e.trim()).toList();
      final loc = parts.length >= 2 ? parts[parts.length - 2] : parts.first;
      if (loc.isNotEmpty && !localities.contains(loc)) localities.add(loc);
    }
    final area = localities.take(2).join(' · ') +
        (localities.length > 2 ? ' +${localities.length - 2}' : '');

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final id = 'PL-${nowMs % 100000}';
    final pool = PoolItem(
      id: id,
      areaCell: area.isEmpty ? '${selected.length} stops' : area,
      category: category,
      pickupIds: selected.map((p) => p.id).toList(),
      totalKg: totalKg,
      thresholdKg: 100,
      status: PoolStatus.ready,
      qrToken: 'TL-POOL-$id-${nowMs % 9999}',
      rateInrPerKg: rate,
      targetProduct: targetProduct.trim(),
      recyclerAccepted: null,
      recyclerId: recycler.id,
      recyclerName: recycler.name,
      collectorId: collector.id,
      collectorName: collector.name,
      collectorPhone: collector.phone,
      totalAmountInr: totalInr,
    );
    pools.insert(0, pool);

    for (final p in selected) {
      p.status = PickupStatus.pooled;
      p.poolId = id;
      p.collectorName = collector.name;
      p.collectorPhone = collector.phone;
    }

    _pushAdminNotification(
      'Pool $id created',
      '${selected.length} pickups · ${totalKg.toStringAsFixed(1)} kg · awaiting ${recycler.name}',
    );

    if (_firebaseReady && !_demoMode) {
      final db = FirebaseFirestore.instance;
      final batch = db.batch();
      batch.set(db.collection('pools').doc(id), {
        'areaCell': pool.areaCell,
        'category': category.name,
        'pickupIds': pool.pickupIds,
        'totalKg': totalKg,
        'thresholdKg': pool.thresholdKg,
        'rateInrPerKg': rate,
        'totalAmountPaise': totalInr * 100,
        'targetProduct': pool.targetProduct,
        'status': PoolStatus.ready.name,
        'qrToken': pool.qrToken,
        'recyclerId': recycler.id,
        'recyclerName': recycler.name,
        'collectorId': collector.id,
        'collectorName': collector.name,
        'collectorPhone': collector.phone,
        'createdAt': FieldValue.serverTimestamp(),
      });
      for (final p in selected) {
        batch.update(db.collection('pickups').doc(p.id), {
          'status': PickupStatus.pooled.name,
          'poolId': id,
          'collectorName': collector.name,
          'collectorPhone': collector.phone,
        });
      }
      batch.commit();
    }
    notifyListeners();
    return pool;
  }

  void setRecyclerVerificationStatus(String status) {
    recyclerVerificationStatus = status;
    notifyListeners();
  }

  void setRecyclerVerificationStatusFor(
      RecyclerAccount recycler, String status) {
    recycler.verificationStatus = status;
    if (recycler.id == _userId) {
      recyclerVerificationStatus = status;
    }
    if (_firebaseReady && !_demoMode) {
      final db = FirebaseFirestore.instance;
      db.collection('users').doc(recycler.id).set({
        'status': status.toLowerCase(),
      }, SetOptions(merge: true));
      db.collection('recyclerProfiles').doc(recycler.id).set({
        'verificationStatus': status.toLowerCase(),
      }, SetOptions(merge: true));
    }
    notifyListeners();
  }

  // ---- NGO Actions ----
  void acceptDonation(DonationOffer offer) {
    offer.status = DonationStatus.accepted;
    offer.ngoName = _userOrg;
    notifyListeners();
  }

  void confirmDonationReceipt(DonationOffer offer) {
    offer.status = DonationStatus.received;
    offer.receiptCode = 'RCP-${offer.id}';
    notifyListeners();
  }
}
