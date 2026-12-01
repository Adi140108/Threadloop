import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/forest_band_background.dart';
import '../authentication/role_selection_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _threadsController;

  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _ringScale;
  late final Animation<double> _ringOpacity;
  late final Animation<double> _textOpacity;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _barFill;

  bool _navigated = false;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    );

    _threadsController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );

    _logoScale = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.42, curve: ThreadLoopMotion.easeMove),
      ),
    );

    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.30, curve: Curves.easeOut),
      ),
    );

    _ringScale = Tween<double>(begin: 0.92, end: 1.38).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.18, 0.62, curve: Curves.easeOut),
      ),
    );

    _ringOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.45), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.45, end: 0.0), weight: 70),
    ]).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.18, 0.62),
      ),
    );

    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.32, 0.62, curve: Curves.easeOut),
      ),
    );

    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.32, 0.62, curve: ThreadLoopMotion.easeMove),
      ),
    );

    _barFill = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.45, 0.96, curve: ThreadLoopMotion.easeMove),
      ),
    );

    _introController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _goToRoleSelection();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      if (reduceMotion) {
        _introController.value = 1.0;
        Future<void>.delayed(const Duration(milliseconds: 900), () {
          _goToRoleSelection();
        });
      } else {
        _threadsController.repeat();
        _introController.forward();
      }
    });
  }

  void _goToRoleSelection() {
    if (_navigated || !mounted) return;
    _navigated = true;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 360),
        pageBuilder: (_, __, ___) => const RoleSelectionScreen(),
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: ThreadLoopMotion.easeMove,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _introController.dispose();
    _threadsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThreadLoopColors.forest900,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(
            painter: WeavePatternPainter(opacity: 0.03),
          ),
          AnimatedBuilder(
            animation: _threadsController,
            builder: (context, _) {
              return CustomPaint(
                painter: HeroThreadsPainter(
                  progress: _threadsController.value,
                  opacity: 0.26,
                ),
              );
            },
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _introController,
                      builder: (context, child) {
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            Transform.scale(
                              scale: _ringScale.value,
                              child: Opacity(
                                opacity: _ringOpacity.value,
                                child: Container(
                                  width: 152,
                                  height: 152,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(28),
                                    border: Border.all(
                                      color: ThreadLoopColors.mint300,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Opacity(
                              opacity: _logoOpacity.value,
                              child: Transform.scale(
                                scale: _logoScale.value,
                                child: child,
                              ),
                            ),
                          ],
                        );
                      },
                      child: Container(
                        width: 144,
                        height: 144,
                        decoration: BoxDecoration(
                          color: ThreadLoopColors.logoBg,
                          borderRadius:
                              BorderRadius.circular(ThreadLoopRadii.lg),
                          border: Border.all(
                            color: ThreadLoopColors.mint300.withOpacity(0.22),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.35),
                              blurRadius: 36,
                              offset: const Offset(0, 18),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.asset(
                          'assets/images/logo.jpg',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    FadeTransition(
                      opacity: _textOpacity,
                      child: SlideTransition(
                        position: _textSlide,
                        child: const Text(
                          'Closed-loop textile network',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: ThreadLoopColors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: 168,
                      child: AnimatedBuilder(
                        animation: _barFill,
                        builder: (context, _) {
                          return ClipRRect(
                            borderRadius:
                                BorderRadius.circular(ThreadLoopRadii.pill),
                            child: Container(
                              height: 6,
                              color: ThreadLoopColors.forest800,
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: _barFill.value.clamp(0.0, 1.0),
                                child: Row(
                                  children: ThreadLoopColors.fabricDyes
                                      .map(
                                        (dye) => Expanded(
                                          child: Container(
                                            margin: const EdgeInsets.only(
                                                right: 1.5),
                                            color: dye,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
