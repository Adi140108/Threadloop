import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/forest_band_background.dart';
import 'auth_screen.dart';

enum AppRole {
  manufacturer(
    title: 'Manufacturers',
    subtitle: 'Book waste pickups, weigh lots and track payouts.',
    tag: 'Garment Units',
    icon: Icons.factory_outlined,
    accentFill: ThreadLoopColors.cottonFill,
    accentText: ThreadLoopColors.cottonText,
    accentTint: ThreadLoopColors.cottonTint,
  ),
  recycler(
    title: 'Recyclers',
    subtitle: 'Claim pooled lots, inspect quality and log output.',
    tag: 'Processing',
    icon: Icons.precision_manufacturing_outlined,
    accentFill: ThreadLoopColors.green600,
    accentText: ThreadLoopColors.okText,
    accentTint: ThreadLoopColors.okBg,
  ),
  ngo(
    title: 'NGO',
    subtitle: 'Request wearable surplus and verify batch receipts.',
    tag: 'Surplus & Aid',
    icon: Icons.volunteer_activism_outlined,
    accentFill: ThreadLoopColors.viscoseFill,
    accentText: ThreadLoopColors.viscoseText,
    accentTint: ThreadLoopColors.viscoseTint,
  ),
  collector(
    title: 'Collector',
    subtitle: 'Verify weights on-site, scan QR tags and run routes.',
    tag: 'Field Ops',
    icon: Icons.local_shipping_outlined,
    accentFill: ThreadLoopColors.polyesterFill,
    accentText: ThreadLoopColors.polyesterText,
    accentTint: ThreadLoopColors.polyesterTint,
  ),
  admin(
    title: 'Admin',
    subtitle: 'Manage area pools, dispatches, pricing and audits.',
    tag: 'Operations',
    icon: Icons.admin_panel_settings_outlined,
    accentFill: ThreadLoopColors.forest900,
    accentText: ThreadLoopColors.forest900,
    accentTint: ThreadLoopColors.mint100,
  );

  const AppRole({
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.icon,
    required this.accentFill,
    required this.accentText,
    required this.accentTint,
  });

  final String title;
  final String subtitle;
  final String tag;
  final IconData icon;
  final Color accentFill;
  final Color accentText;
  final Color accentTint;
}

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  static const List<AppRole> _primaryRoles = [
    AppRole.manufacturer,
    AppRole.recycler,
    AppRole.collector,
  ];

  AppRole? _selectedRole;

  void _openRole(AppRole role) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AuthScreen(role: role),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThreadLoopColors.paper,
      body: Column(
        children: [
          // Forest header band (DESIGN.md §2.5)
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
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top bar: large wordmark logo on left, small Admin box at top right corner
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              height: 52,
                              decoration: BoxDecoration(
                                color: ThreadLoopColors.logoBg,
                                borderRadius: BorderRadius.circular(
                                  ThreadLoopRadii.md,
                                ),
                                border: Border.all(
                                  color: ThreadLoopColors.mint300
                                      .withOpacity(0.28),
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: AspectRatio(
                                aspectRatio: 2.2,
                                child: Image.asset(
                                  'assets/images/splash_wordmark.jpg',
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            _AdminCornerBox(
                              onTap: () => _openRole(AppRole.admin),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Choose your role',
                          style: TextStyle(
                            color: ThreadLoopColors.white,
                            fontSize: 28,
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Select how you work in the closed-loop textile network.',
                          style: TextStyle(
                            color: ThreadLoopColors.mist,
                            fontSize: 15,
                            height: 1.4,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Paper body band with full-height evenly spaced role cards
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final useExpanded = constraints.maxHeight >= 360;
                final cards = <Widget>[
                  for (int i = 0; i < _primaryRoles.length; i++) ...[
                    if (i > 0) const SizedBox(height: 14),
                    if (useExpanded)
                      Expanded(
                        child: _RoleCard(
                          role: _primaryRoles[i],
                          selected: _selectedRole == _primaryRoles[i],
                          onTap: () {
                            setState(() {
                              _selectedRole = _primaryRoles[i];
                            });
                          },
                        ),
                      )
                    else
                      _RoleCard(
                        role: _primaryRoles[i],
                        selected: _selectedRole == _primaryRoles[i],
                        onTap: () {
                          setState(() {
                            _selectedRole = _primaryRoles[i];
                          });
                        },
                      ),
                  ],
                ];

                if (useExpanded) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: cards,
                    ),
                  );
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: cards,
                  ),
                );
              },
            ),
          ),

          // Bottom action bar: single filled primary button (DESIGN.md §1, §6)
          Container(
            decoration: const BoxDecoration(
              color: ThreadLoopColors.white,
              border: Border(
                top: BorderSide(color: ThreadLoopColors.line, width: 1),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton(
                    onPressed: _selectedRole == null
                        ? null
                        : () => _openRole(_selectedRole!),
                    style: FilledButton.styleFrom(
                      backgroundColor: ThreadLoopColors.green700,
                      disabledBackgroundColor: ThreadLoopColors.line,
                      foregroundColor: ThreadLoopColors.white,
                      disabledForegroundColor: ThreadLoopColors.muted,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: Text(
                      _selectedRole == null
                          ? 'Select a role to continue'
                          : 'Continue as ${_selectedRole!.title}',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminCornerBox extends StatelessWidget {
  const _AdminCornerBox({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ThreadLoopColors.forest800,
      borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40, minWidth: 82),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ThreadLoopRadii.sm),
            border: Border.all(
              color: ThreadLoopColors.mint300.withOpacity(0.48),
              width: 1,
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.shield_outlined,
                size: 16,
                color: ThreadLoopColors.mint300,
              ),
              SizedBox(width: 6),
              Text(
                'Admin',
                style: TextStyle(
                  color: ThreadLoopColors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.role,
    required this.selected,
    required this.onTap,
  });

  final AppRole role;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? ThreadLoopColors.mint50 : ThreadLoopColors.white,
      borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
        child: AnimatedContainer(
          duration: ThreadLoopMotion.quick,
          curve: Curves.easeOut,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
            border: Border.all(
              color:
                  selected ? ThreadLoopColors.green700 : ThreadLoopColors.line,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: role.accentTint,
                  borderRadius: BorderRadius.circular(ThreadLoopRadii.md),
                ),
                child: Icon(
                  role.icon,
                  color: role.accentText,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          role.title,
                          style: const TextStyle(
                            color: ThreadLoopColors.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: role.accentTint,
                              borderRadius: BorderRadius.circular(
                                ThreadLoopRadii.pill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: role.accentFill,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    role.tag,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: role.accentText,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      role.subtitle,
                      style: const TextStyle(
                        color: ThreadLoopColors.muted,
                        fontSize: 14,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected ? Icons.check_circle : Icons.chevron_right,
                color: selected
                    ? ThreadLoopColors.green700
                    : ThreadLoopColors.lineStrong,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
