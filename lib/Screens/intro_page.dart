import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:movcheck/providers/auth_gate.dart';

// ─── Entry Point ────────────────────────────────────────────────────────────
class IntroPage extends StatefulWidget {
  const IntroPage({super.key});

  @override
  State<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends State<IntroPage> with TickerProviderStateMixin {
  // ── Controllers ──────────────────────────────────────────────────────────
  late final AnimationController _masterCtrl;
  late final AnimationController _particleCtrl;
  late final AnimationController _pulseCtrl;
  late final AnimationController _scanCtrl;

  // ── Animations ────────────────────────────────────────────────────────────
  late final Animation<double> _bgReveal;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _titleSlide;
  late final Animation<double> _titleFade;
  late final Animation<double> _taglineSlide;
  late final Animation<double> _taglineFade;
  late final Animation<double> _dividerWidth;
  late final Animation<double> _ctaFade;
  late final Animation<double> _ctaSlide;
  late final Animation<double> _pulse;
  late final Animation<double> _scanLine;

  // ── Particles ─────────────────────────────────────────────────────────────
  final List<_Particle> _particles = [];


  @override
  void initState() {
    super.initState();

    // Generate particles
    final seedRng = math.Random();
    for (int i = 0; i < 60; i++) {
      _particles.add(_Particle(
        x: seedRng.nextDouble(),
        y: seedRng.nextDouble(),
        size: seedRng.nextDouble() * 2.5 + 0.5,
        speed: seedRng.nextDouble() * 0.003 + 0.001,
        opacity: seedRng.nextDouble() * 0.6 + 0.1,
        hue: seedRng.nextDouble() * 40 + 30,
      ));
    }

    // ── Master timeline (3.8 s) ───────────────────────────────────────────
    _masterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3800),
    )..forward();

    CurvedAnimation curved(
      double begin,
      double end, {
      Curve curve = Curves.easeOutCubic,
    }) =>
        CurvedAnimation(
          parent: _masterCtrl,
          curve: Interval(begin, end, curve: curve),
        );

    _bgReveal = Tween<double>(begin: 0.0, end: 1.0).animate(curved(0.0, 0.25));
    _logoScale = Tween<double>(begin: 0.4, end: 1.0)
        .animate(curved(0.15, 0.40, curve: Curves.elasticOut));
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(curved(0.15, 0.35));
    _titleSlide =
        Tween<double>(begin: 60.0, end: 0.0).animate(curved(0.30, 0.55));
    _titleFade =
        Tween<double>(begin: 0.0, end: 1.0).animate(curved(0.30, 0.55));
    _dividerWidth =
        Tween<double>(begin: 0.0, end: 1.0).animate(curved(0.50, 0.65));
    _taglineSlide =
        Tween<double>(begin: 40.0, end: 0.0).animate(curved(0.55, 0.75));
    _taglineFade =
        Tween<double>(begin: 0.0, end: 1.0).animate(curved(0.55, 0.75));
    _ctaSlide =
        Tween<double>(begin: 50.0, end: 0.0).animate(curved(0.72, 0.92));
    _ctaFade = Tween<double>(begin: 0.0, end: 1.0).animate(curved(0.72, 0.92));

    // ── Continuous animations ─────────────────────────────────────────────
    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _scanCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
    _scanLine = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _scanCtrl, curve: Curves.linear),
    );

    _particleCtrl.addListener(() {
      if (mounted) {
        setState(() {
          for (final p in _particles) {
            p.y -= p.speed;
            if (p.y < 0) p.y = 1.0;
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _masterCtrl.dispose();
    _particleCtrl.dispose();
    _pulseCtrl.dispose();
    _scanCtrl.dispose();
    super.dispose();
  }

  void _navigateToApp() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const AuthGate(),
        transitionDuration: const Duration(milliseconds: 900),
        transitionsBuilder: (_, anim, __, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: anim, curve: Curves.easeInOut),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF080810),
      body: Stack(
        children: [
          // 1. Background gradient
          AnimatedBuilder(
            animation: _bgReveal,
            builder: (_, __) => Opacity(
              opacity: _bgReveal.value,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.0, -0.3),
                    radius: 1.2,
                    colors: [
                      Color(0xFF1A1020),
                      Color(0xFF0D0B18),
                      Color(0xFF080810),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 2. Floating particles
          AnimatedBuilder(
            animation: _particleCtrl,
            builder: (_, __) => CustomPaint(
              size: size,
              painter: _ParticlePainter(_particles),
            ),
          ),

          // 3. Horizontal scan line
          AnimatedBuilder(
            animation: Listenable.merge([_scanLine, _bgReveal]),
            builder: (_, __) => Opacity(
              opacity: _bgReveal.value * 0.4,
              child: Align(
                alignment: Alignment(0, _scanLine.value * 2 - 1),
                child: Container(
                  height: 1,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        const Color(0xFFFFAA00).withValues(alpha: 0.6),
                        const Color(0xFFFF6B00).withValues(alpha: 0.8),
                        const Color(0xFFFFAA00).withValues(alpha: 0.6),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 4. Radial glow behind logo
          AnimatedBuilder(
            animation: Listenable.merge([_logoFade, _pulse]),
            builder: (_, __) => Align(
              alignment: const Alignment(0, -0.15),
              child: Opacity(
                opacity: _logoFade.value * 0.5,
                child: Transform.scale(
                  scale: _pulse.value,
                  child: Container(
                    width: 320,
                    height: 320,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFFFF8C00).withValues(alpha: 0.25),
                          const Color(0xFFFF4500).withValues(alpha: 0.08),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 5. Main content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo
                AnimatedBuilder(
                  animation: Listenable.merge([_logoScale, _logoFade]),
                  builder: (_, __) => Transform.scale(
                    scale: _logoScale.value,
                    child: Opacity(
                      opacity: _logoFade.value,
                      child: const _LogoWidget(),
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // Title
                AnimatedBuilder(
                  animation: Listenable.merge([_titleSlide, _titleFade]),
                  builder: (_, __) => Transform.translate(
                    offset: Offset(0, _titleSlide.value),
                    child: Opacity(
                      opacity: _titleFade.value,
                      child: ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [
                            Color(0xFFFFD080),
                            Color(0xFFFF8C00),
                            Color(0xFFFF4500),
                          ],
                        ).createShader(bounds),
                        child: const Text(
                          'MOVIEFLIX',
                          style: TextStyle(
                            fontFamily: 'ClashDisplay',
                            fontSize: 44,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Divider
                AnimatedBuilder(
                  animation: _dividerWidth,
                  builder: (_, __) => SizedBox(
                    width: 240 * _dividerWidth.value,
                    height: 1,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            Color(0xFFFF8C00),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Tagline
                AnimatedBuilder(
                  animation: Listenable.merge([_taglineSlide, _taglineFade]),
                  builder: (_, __) => Transform.translate(
                    offset: Offset(0, _taglineSlide.value),
                    child: Opacity(
                      opacity: _taglineFade.value,
                      child: const Text(
                        'YOUR UNIVERSE OF STORIES',
                        style: TextStyle(
                          fontFamily: 'Product',
                          fontSize: 12,
                          fontWeight: FontWeight.w200,
                          letterSpacing: 5,
                          color: Color(0xFF8888AA),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 64),

                // CTA Button
                AnimatedBuilder(
                  animation: Listenable.merge([_ctaSlide, _ctaFade]),
                  builder: (_, __) => Transform.translate(
                    offset: Offset(0, _ctaSlide.value),
                    child: Opacity(
                      opacity: _ctaFade.value,
                      child: _GlowButton(onTap: _navigateToApp),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 6. Corner decorations
          AnimatedBuilder(
            animation: _bgReveal,
            builder: (_, __) => Opacity(
              opacity: _bgReveal.value,
              child: const _CornerDecorations(),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Logo Widget ─────────────────────────────────────────────────────────────
class _LogoWidget extends StatelessWidget {
  const _LogoWidget();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Outer ring
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFFF8C00).withValues(alpha: 0.3),
              width: 1,
            ),
          ),
        ),
        // Middle ring
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFFF8C00).withValues(alpha: 0.5),
              width: 1.5,
            ),
            gradient: RadialGradient(
              colors: [
                const Color(0xFF1E1010).withValues(alpha: 0.8),
                const Color(0xFF0D0B18).withValues(alpha: 0.9),
              ],
            ),
          ),
        ),
        // Play icon circle
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFF8C00),
                Color(0xFFFF4500),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF6600).withValues(alpha: 0.6),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: const Icon(
            Icons.play_arrow_rounded,
            color: Colors.white,
            size: 32,
          ),
        ),
      ],
    );
  }
}

// ─── Glow CTA Button ─────────────────────────────────────────────────────────
class _GlowButton extends StatefulWidget {
  final VoidCallback onTap;
  const _GlowButton({required this.onTap});

  @override
  State<_GlowButton> createState() => _GlowButtonState();
}

class _GlowButtonState extends State<_GlowButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hoverCtrl;
  late final Animation<double> _hoverScale;
  late final Animation<double> _glowIntensity;

  @override
  void initState() {
    super.initState();
    _hoverCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _hoverScale = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(parent: _hoverCtrl, curve: Curves.easeOut),
    );
    _glowIntensity = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _hoverCtrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _hoverCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _hoverCtrl,
      builder: (_, __) => Transform.scale(
        scale: _hoverScale.value,
        child: GestureDetector(
          onTapDown: (_) => _hoverCtrl.forward(),
          onTapUp: (_) {
            _hoverCtrl.reverse();
            widget.onTap();
          },
          onTapCancel: () => _hoverCtrl.reverse(),
          child: Container(
            width: 220,
            height: 54,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(
                colors: [Color(0xFFFF8C00), Color(0xFFFF4500)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF6600)
                      .withValues(alpha: 0.5 * _glowIntensity.value),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
                BoxShadow(
                  color: const Color(0xFFFF4500)
                      .withValues(alpha: 0.3 * _glowIntensity.value),
                  blurRadius: 48,
                  spreadRadius: 4,
                ),
              ],
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
            ),
            child: Stack(
              children: [
                // Shimmer highlight
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 27,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(30),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.15),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                // Label
                const Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'GET STARTED',
                        style: TextStyle(
                          fontFamily: 'ClashDisplay',
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 4,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 10),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Corner Decorations ───────────────────────────────────────────────────────
class _CornerDecorations extends StatelessWidget {
  const _CornerDecorations();

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFFFF8C00);
    const lineLen = 24.0;
    const lineThick = 1.5;
    const pad = 28.0;

    Widget corner({required bool flipX, required bool flipY}) {
      return Transform.scale(
        scaleX: flipX ? -1 : 1,
        scaleY: flipY ? -1 : 1,
        child: SizedBox(
          width: lineLen + lineThick,
          height: lineLen + lineThick,
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                child: Container(
                  width: lineLen,
                  height: lineThick,
                  color: color.withValues(alpha: 0.25),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                child: Container(
                  width: lineThick,
                  height: lineLen,
                  color: color.withValues(alpha: 0.25),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      children: [
        Positioned(
            top: pad, left: pad, child: corner(flipX: false, flipY: false)),
        Positioned(
            top: pad, right: pad, child: corner(flipX: true, flipY: false)),
        Positioned(
            bottom: pad, left: pad, child: corner(flipX: false, flipY: true)),
        Positioned(
            bottom: pad, right: pad, child: corner(flipX: true, flipY: true)),
      ],
    );
  }
}

// ─── Particle Model ───────────────────────────────────────────────────────────
class _Particle {
  double x, y, size, speed, opacity, hue;

  _Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.opacity,
    required this.hue,
  });
}

// ─── Particle Painter ─────────────────────────────────────────────────────────
class _ParticlePainter extends CustomPainter {
  final List<_Particle> particles;
  _ParticlePainter(this.particles);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final paint = Paint()
        ..color = HSLColor.fromAHSL(p.opacity, p.hue, 1.0, 0.6).toColor()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
      canvas.drawCircle(
        Offset(p.x * size.width, p.y * size.height),
        p.size,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter old) => true;
}
