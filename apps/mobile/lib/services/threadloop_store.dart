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

  Future<void> initFirebase() async {
    try {
      await Firebase.initializeApp();
      _firebaseReady = true;
    } catch (_) {
      _firebaseReady = false;
    }
    notifyListeners();
  }

  void _clearAllData() {
    pickups.clear();
    pools.clear();
    lots.clear();
    batches.clear();
    donations.clear();
    collectors.clear();
  }

  void _seedDemoData() {
    _clearAllData();

    pickups.addAll([
      PickupItem(
        id: 'PK-1041',
        sellerId: 'demo-manufacturer',
        sellerName: 'Sree Meenakshi Textile',
        address: '14, T.N.K Puram Main Rd, Tiruppur',
        fabric: FabricType.cotton,
        declaredKg: 40.0,
        aiSorted: false,
        aiConfidence: 0.86,
        aiReason: 'Mixed multi-colour cut pieces with minor plastic trim.',
        category: WasteCategory.unsorted,
        rateInr: 22,
        estInr: 880,
        distanceKm: 4.2,
        status: PickupStatus.pooled,
        collectorName: 'Karthik M.',
        collectorPhone: '+91 98422 11408',
        qrToken: 'TL-PK-1041-A8F2',
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      ),
      PickupItem(
        id: 'PK-1042',
        sellerId: 'demo-manufacturer',
        sellerName: 'Kaveri Stitching Unit',
        address: '88, Avinashi Rd, Tiruppur',
        fabric: FabricType.cotton,
        declaredKg: 35.0,
        aiSorted: true,
        aiConfidence: 0.91,
        aiReason: 'Single-colour indigo cotton clips, clean.',
        category: WasteCategory.sortedNatural,
        rateInr: 40,
        estInr: 1400,
        distanceKm: 1.4,
        status: PickupStatus.booked,
        qrToken: 'TL-PK-1042-C3E9',
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      PickupItem(
        id: 'PK-1043',
        sellerId: 'demo-manufacturer',
        sellerName: 'Velavan Garments',
        address: '21, Kangeyam Rd, Tiruppur',
        fabric: FabricType.polyester,
        declaredKg: 35.0,
        aiSorted: true,
        aiConfidence: 0.88,
        aiReason: 'Sorted coral polyester offcuts, no trash.',
        category: WasteCategory.sortedSynthetic,
        rateInr: 25,
        estInr: 875,
        distanceKm: 2.7,
        status: PickupStatus.pooled,
        collectorName: 'Karthik M.',
        collectorPhone: '+91 98422 11408',
        qrToken: 'TL-PK-1043-9B11',
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
      ),
    ]);

    pools.addAll([
      PoolItem(
        id: 'PL-501',
        areaCell: 'tdr5x · T.N.K Puram',
        category: WasteCategory.unsorted,
        pickupIds: ['PK-1041', 'PK-1042', 'PK-1043'],
        totalKg: 110.0,
        thresholdKg: 100.0,
        status: PoolStatus.dispatched,
        qrToken: 'TL-POOL-501-F7D0',
        rateInrPerKg: 22,
        targetProduct: 'Recycled Cotton Yarn',
        recyclerAccepted: true,
      ),
      PoolItem(
        id: 'PL-502',
        areaCell: 'tdr5y · Palladam Rd',
        category: WasteCategory.sortedNatural,
        pickupIds: ['PK-1039'],
        totalKg: 105.0,
        thresholdKg: 100.0,
        status: PoolStatus.ready,
        qrToken: 'TL-POOL-502-4A21',
        rateInrPerKg: 40,
        targetProduct: 'Recycled Combed Cotton Yarn',
        recyclerAccepted: null,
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

    collectors.add(
      CollectorAccount(
        id: 'COL-01',
        name: 'Karthik M.',
        phone: '+91 98422 11408',
        email: 'karthik@threadloop.in',
      ),
    );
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
    _seedDemoData();
    notifyListeners();
  }

  Future<void> _loadAccountDataFromFirestore(String uid, AppRole role) async {
    _clearAllData();
    if (!_firebaseReady) return;

    final db = FirebaseFirestore.instance;
    try {
      Query<Map<String, dynamic>> pickupQuery = db.collection('pickups');
      if (role == AppRole.manufacturer) {
        pickupQuery = pickupQuery.where('sellerId', isEqualTo: uid);
      } else if (role == AppRole.collector) {
        pickupQuery =
            pickupQuery.where('status', whereIn: ['booked', 'pooled', 'dispatched']);
      }

      final pickupSnap = await pickupQuery.get();
      for (final doc in pickupSnap.docs) {
        pickups.add(_pickupFromDoc(doc.id, doc.data()));
      }
      pickups.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      Query<Map<String, dynamic>> donationQuery = db.collection('donations');
      if (role == AppRole.manufacturer) {
        donationQuery = donationQuery.where('donorId', isEqualTo: uid);
      }
      final donationSnap = await donationQuery.get();
      for (final doc in donationSnap.docs) {
        donations.add(_donationFromDoc(doc.id, doc.data()));
      }
    } catch (_) {
      // Keep strict empty list if query fails or index not created yet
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
        if (licenseB2Key != null) 'licenseB2Key': licenseB2Key,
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
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        return 'Google sign-in cancelled.';
      }
      final googleAuth = await googleUser.authentication;
      final cred = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final userCred = await FirebaseAuth.instance.signInWithCredential(cred);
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
      _userOrg =
          (doc.data()?['orgName'] as String?)?.trim().isNotEmpty == true
              ? doc.data()!['orgName'] as String
              : _userName;
      _userEmail = user.email ?? '';
      _userPhone = (doc.data()?['phone'] as String?) ?? '';
      _userAddress = (doc.data()?['address'] as String?) ?? '';
      _userPriorDisposal =
          (doc.data()?['priorDisposal'] as String?) ?? 'burnt';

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
    _demoMode = false;
    _currentRole = null;
    _userId = '';
    _clearAllData();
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
    pickup.customFabricName =
        (aiSorted && effectiveFabric == FabricType.other &&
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

    // Once collected from everyone, move waitingForDispatch pools -> dispatched (Receive Lot)
    final activePickups = pickups.where((p) =>
        p.status != PickupStatus.rejected &&
        p.status != PickupStatus.cancelled);
    final allCollected = activePickups.isNotEmpty &&
        activePickups.every((p) => p.status == PickupStatus.collected);

    if (allCollected) {
      for (final pool in pools) {
        if (pool.status == PoolStatus.waitingForDispatch) {
          pool.status = PoolStatus.dispatched;
          if (_firebaseReady && !_demoMode) {
            FirebaseFirestore.instance.collection('pools').doc(pool.id).set({
              'status': PoolStatus.dispatched.name,
            }, SetOptions(merge: true));
          }
        }
      }
    }

    if (_firebaseReady && !_demoMode) {
      FirebaseFirestore.instance.collection('pickups').doc(pickup.id).update({
        'status': PickupStatus.collected.name,
      });
    }
    notifyListeners();
  }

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
      adminNotifications.insert(
        0,
        AdminNotificationItem(
          id: 'NTF-${DateTime.now().millisecondsSinceEpoch % 10000}',
          title: 'Pool ${pool.id} Accepted by Recycler',
          subtitle: 'Waiting for collector QR scan & dispatch.',
          createdAt: DateTime.now(),
        ),
      );
    } else {
      pool.status = PoolStatus.declined;
      adminNotifications.insert(
        0,
        AdminNotificationItem(
          id: 'NTF-${DateTime.now().millisecondsSinceEpoch % 10000}',
          title: 'Pool ${pool.id} Declined',
          subtitle: '${pool.areaCell} · Needs reassignment.',
          createdAt: DateTime.now(),
        ),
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
    adminNotifications.insert(
      0,
      AdminNotificationItem(
        id: 'NTF-${DateTime.now().millisecondsSinceEpoch % 10000}',
        title: 'Input Batch $id Received',
        subtitle:
            'From ${pool.id} · ${kgReceived.toStringAsFixed(1)} kg · ${pool.targetProduct}',
        createdAt: DateTime.now(),
      ),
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
    adminNotifications.insert(
      0,
      AdminNotificationItem(
        id: 'NTF-${DateTime.now().millisecondsSinceEpoch % 10000}',
        title: 'Output Batch $outNo Generated',
        subtitle:
            'Input: ${batch.inputBatchNumber} · $itemMade · ${quantityGenerated.toStringAsFixed(1)} $unitSuffix',
        createdAt: DateTime.now(),
      ),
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
    adminNotifications.insert(
      0,
      AdminNotificationItem(
        id: 'NTF-${DateTime.now().millisecondsSinceEpoch % 10000}',
        title: 'Output Batch ${batch.outputBatchNumber} Collected',
        subtitle: '${batch.itemMade} collected by field collector.',
        createdAt: DateTime.now(),
      ),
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
      FirebaseFirestore.instance
          .collection('users')
          .doc(collector.id)
          .delete();
    }
    notifyListeners();
  }

  void deleteAdminNotification(AdminNotificationItem item) {
    adminNotifications.removeWhere((n) => n.id == item.id);
    notifyListeners();
  }

  void clearAdminNotifications() {
    adminNotifications.clear();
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

  void setRecyclerVerificationStatus(String status) {
    recyclerVerificationStatus = status;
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
