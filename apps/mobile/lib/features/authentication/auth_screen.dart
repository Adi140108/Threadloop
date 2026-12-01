import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../models/threadloop_models.dart';
import '../../services/backblaze_service.dart';
import '../../services/threadloop_store.dart';
import '../../widgets/design_components.dart';
import '../../widgets/forest_band_background.dart';
import '../admin/admin_home.dart';
import '../collector/collector_home.dart';
import '../manufacturer/manufacturer_home.dart';
import '../ngo/ngo_home.dart';
import '../recycler/recycler_home.dart';
import 'role_selection_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.role});

  final AppRole role;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegister = false;
  bool _loading = false;
  String? _error;

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _orgCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _bankAccountCtrl = TextEditingController();
  final _ifscCtrl = TextEditingController();
  final _licenseCtrl = TextEditingController();
  final List<TextEditingController> _productCtrls = [
    TextEditingController(),
  ];
  final List<TextEditingController> _productPriceCtrls = [
    TextEditingController(),
  ];
  String? _licensePdfName;
  String? _licenseB2Key;
  String? _licensePdfPath;
  String _priorDisposal = 'burnt';

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _orgCtrl.dispose();
    _addressCtrl.dispose();
    _bankAccountCtrl.dispose();
    _ifscCtrl.dispose();
    _licenseCtrl.dispose();
    for (final c in _productCtrls) {
      c.dispose();
    }
    for (final c in _productPriceCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickLicensePdf() async {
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
      userId: 'reg_${DateTime.now().millisecondsSinceEpoch}',
    );
    if (!mounted) return;
    setState(() {
      _licensePdfName = uploaded.fileName;
      _licenseB2Key = uploaded.b2Key;
      _licensePdfPath = path;
    });
  }

  void _navigateToWorkspace() {
    final Widget destination = switch (widget.role) {
      AppRole.manufacturer => const ManufacturerHomeScreen(),
      AppRole.collector => const CollectorHomeScreen(),
      AppRole.recycler => const RecyclerHomeScreen(),
      AppRole.ngo => const NgoHomeScreen(),
      AppRole.admin => const AdminHomeScreen(),
    };

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => destination),
    );
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final store = ThreadLoopStore.instance;
    String? err;
    if (_isRegister) {
      err = await store.registerWithEmail(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
        name: _nameCtrl.text,
        phone: _phoneCtrl.text,
        orgName: _orgCtrl.text,
        address: _addressCtrl.text,
        role: widget.role,
        priorDisposal:
            widget.role == AppRole.manufacturer ? _priorDisposal : null,
        bankAccount: (widget.role == AppRole.manufacturer ||
                widget.role == AppRole.recycler)
            ? _bankAccountCtrl.text
            : null,
        ifscCode: (widget.role == AppRole.manufacturer ||
                widget.role == AppRole.recycler)
            ? _ifscCtrl.text
            : null,
        licenseNo:
            widget.role == AppRole.recycler ? _licenseCtrl.text : null,
        licensePdfName:
            widget.role == AppRole.recycler ? _licensePdfName : null,
        licenseB2Key:
            widget.role == AppRole.recycler ? _licenseB2Key : null,
        licensePdfPath:
            widget.role == AppRole.recycler ? _licensePdfPath : null,
        productsMade: widget.role == AppRole.recycler
            ? List.generate(
                _productCtrls.length,
                (i) => RecyclerProduct(
                  name: _productCtrls[i].text,
                  priceInr: int.tryParse(_productPriceCtrls[i].text.trim()) ?? 0,
                ),
              )
            : null,
      );
    } else {
      err = await store.signInWithEmail(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
        role: widget.role,
      );
    }

    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = err;
    });

    if (err == null) {
      _navigateToWorkspace();
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final err = await ThreadLoopStore.instance.signInWithGoogle(
      role: widget.role,
    );

    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = err;
    });

    if (err == null) {
      _navigateToWorkspace();
    }
  }

  void _bypass() {
    ThreadLoopStore.instance.enterDemoMode(widget.role);
    _navigateToWorkspace();
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.role;
    final firebaseReady = ThreadLoopStore.instance.isFirebaseReady;

    return Scaffold(
      backgroundColor: ThreadLoopColors.paper,
      body: Column(
        children: [
          // Forest header band
          Container(
            width: double.infinity,
            color: ThreadLoopColors.forest900,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: CustomPaint(
                    painter: WeavePatternPainter(opacity: 0.03),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.arrow_back,
                                  color: ThreadLoopColors.white),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: ThreadLoopColors.forest800,
                                borderRadius: BorderRadius.circular(
                                    ThreadLoopRadii.pill),
                                border: Border.all(
                                  color: ThreadLoopColors.mint300
                                      .withOpacity(0.4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(role.icon,
                                      size: 14,
                                      color: ThreadLoopColors.mint300),
                                  const SizedBox(width: 6),
                                  Text(
                                    role.title,
                                    style: const TextStyle(
                                      color: ThreadLoopColors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            _isRegister
                                ? 'Register · ${role.title}'
                                : 'Sign in · ${role.title}',
                            style: const TextStyle(
                              color: ThreadLoopColors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            role.subtitle,
                            style: const TextStyle(
                              color: ThreadLoopColors.mist,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Form body
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (role == AppRole.collector || role == AppRole.admin)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ThreadLoopColors.mint50,
                      borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                      border: Border.all(color: ThreadLoopColors.mint100),
                    ),
                    child: Text(
                      role == AppRole.collector
                          ? 'Collector accounts are created by Admin. Sign in with the email and password given by Admin.'
                          : 'Admin sign in uses fixed credentials.',
                      style: const TextStyle(
                        color: ThreadLoopColors.green700,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                else ...[
                  // Login / Register toggle
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: ThreadLoopColors.white,
                      borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                      border: Border.all(color: ThreadLoopColors.line),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _ModeTab(
                            label: 'Login',
                            selected: !_isRegister,
                            onTap: () => setState(() {
                              _isRegister = false;
                              _error = null;
                            }),
                          ),
                        ),
                        Expanded(
                          child: _ModeTab(
                            label: 'Register',
                            selected: _isRegister,
                            onTap: () => setState(() {
                              _isRegister = true;
                              _error = null;
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                if (!firebaseReady)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ThreadLoopColors.attentionBg,
                      borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                    ),
                    child: const Text(
                      'Firebase config (google-services.json) not added yet. You can use the Bypass button below to explore all features.',
                      style: TextStyle(
                        color: ThreadLoopColors.attentionText,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),

                if (_error != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ThreadLoopColors.problemBg,
                      borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: ThreadLoopColors.problemText,
                        fontSize: 13,
                      ),
                    ),
                  ),

                if (_isRegister) ...[
                  _field(_nameCtrl, 'Full name'),
                  const SizedBox(height: 12),
                  _field(_phoneCtrl, 'Phone number',
                      keyboardType: TextInputType.phone),
                  const SizedBox(height: 12),
                  _field(
                    _orgCtrl,
                    switch (role) {
                      AppRole.manufacturer => 'Garment unit / factory name',
                      AppRole.recycler => 'Recycling / spinning mill name',
                      AppRole.ngo => 'NGO / organization name',
                      AppRole.collector => 'Collector ID / zone',
                      AppRole.admin => 'Admin department',
                    },
                  ),
                  const SizedBox(height: 12),
                  _field(_addressCtrl, 'Address (Tiruppur)'),
                  const SizedBox(height: 12),
                  if (role == AppRole.manufacturer || role == AppRole.recycler) ...[
                    _field(
                      _bankAccountCtrl,
                      'Bank Account Number',
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    _field(_ifscCtrl, 'IFSC Code'),
                    const SizedBox(height: 12),
                  ],
                  if (role == AppRole.manufacturer) ...[
                    const Text(
                      'What did you do with this waste before?',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: ThreadLoopColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: _priorDisposal,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: ThreadLoopColors.white,
                        border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(ThreadLoopRadii.sm),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'burnt', child: Text('Burnt')),
                        DropdownMenuItem(
                            value: 'dumped',
                            child: Text('Dumped with garbage')),
                        DropdownMenuItem(
                            value: 'given_free',
                            child: Text('Given away free')),
                        DropdownMenuItem(
                            value: 'scrap_trader',
                            child: Text('Sold to scrap trader')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _priorDisposal = v);
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (role == AppRole.recycler) ...[
                    _field(_licenseCtrl, 'Recycling / Pollution License Number'),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ThreadLoopColors.white,
                        borderRadius:
                            BorderRadius.circular(ThreadLoopRadii.sm),
                        border: Border.all(color: ThreadLoopColors.lineStrong),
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
                                  _licensePdfName ?? 'License PDF (Backblaze B2)',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                if (_licenseB2Key != null)
                                  Text(
                                    'B2: $_licenseB2Key',
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 11,
                                      color: ThreadLoopColors.green700,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _pickLicensePdf,
                            child: Text(_licensePdfName == null
                                ? 'Upload PDF'
                                : 'Change'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Products made',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: ThreadLoopColors.ink,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Add another product',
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
                              child: _field(
                                _productCtrls[i],
                                'Product ${i + 1} (e.g. Yarn)',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 1,
                              child: _field(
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
                  ],
                ],

                _field(_emailCtrl, 'Email address',
                    keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 12),
                _field(_passwordCtrl, 'Password', obscureText: true),
                const SizedBox(height: 20),

                // Primary Auth Button
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    onPressed: _loading ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: ThreadLoopColors.green700,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                      ),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: ThreadLoopColors.white,
                            ),
                          )
                        : Text(
                            _isRegister
                                ? 'Register as ${role.title}'
                                : 'Login as ${role.title}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),

                // Google Sign-In / Register option (not shown for Collector or Admin)
                if (widget.role != AppRole.collector &&
                    widget.role != AppRole.admin) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _loading ? null : _signInWithGoogle,
                      icon: const GoogleLogoIcon(size: 20),
                      label: Text(
                        _isRegister
                            ? 'Register with Google'
                            : 'Continue with Google',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ThreadLoopColors.ink,
                        backgroundColor: ThreadLoopColors.white,
                        side: const BorderSide(
                            color: ThreadLoopColors.lineStrong),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(ThreadLoopRadii.sm),
                        ),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // Bypass Button below Login/Register
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: _bypass,
                    icon: const Icon(Icons.fast_forward_outlined, size: 18),
                    label: Text('Bypass · Enter ${role.title} (Demo)'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ThreadLoopColors.ink,
                      backgroundColor: ThreadLoopColors.white,
                      side: const BorderSide(color: ThreadLoopColors.lineStrong),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                      ),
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

  Widget _field(
    TextEditingController ctrl,
    String label, {
    bool obscureText = false,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: ctrl,
      obscureText: obscureText,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: ThreadLoopColors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
        ),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? ThreadLoopColors.forest900 : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? ThreadLoopColors.white : ThreadLoopColors.muted,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
