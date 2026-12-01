import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Alt bar renkleri (uygulamanın mevcut yeşil temasıyla aynı).
class _NavColors {
  _NavColors._();

  static const Color primary = Color(0xFF10B981);
  static const Color primaryDark = Color(0xFF059669);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color inactive = Color(0xFF94A3B8);
}

/// Sekmeler arası geçişi animasyonlu yapar (solma + hafif yukarı kayma).
/// Tüm sekmeler canlı kalır, yani sayfa durumları (scroll, açık alt sayfa) korunur.
class AnimatedBranchContainer extends StatelessWidget {
  final int currentIndex;
  final List<Widget> children;

  const AnimatedBranchContainer({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        for (int i = 0; i < children.length; i++)
          _AnimatedBranch(active: i == currentIndex, child: children[i]),
      ],
    );
  }
}

class _AnimatedBranch extends StatefulWidget {
  final bool active;
  final Widget child;

  const _AnimatedBranch({required this.active, required this.child});

  @override
  State<_AnimatedBranch> createState() => _AnimatedBranchState();
}

class _AnimatedBranchState extends State<_AnimatedBranch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curve;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      value: widget.active ? 1 : 0,
    );
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.03),
      end: Offset.zero,
    ).animate(_curve);
  }

  @override
  void didUpdateWidget(covariant _AnimatedBranch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != oldWidget.active) {
      widget.active ? _controller.forward() : _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final hidden = _controller.isDismissed;
        return Offstage(
          offstage: hidden,
          child: TickerMode(
            enabled: !hidden,
            child: IgnorePointer(ignoring: !widget.active, child: child),
          ),
        );
      },
      child: FadeTransition(
        opacity: _curve,
        child: SlideTransition(position: _slide, child: widget.child),
      ),
    );
  }
}

class AppScreen extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const AppScreen({super.key, required this.navigationShell});

  // Branch sırası router.dart ile aynı: 0 = Home, 1 = Scanner, 2 = Profile
  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      // Aktif sekmeye tekrar basılırsa o sekmenin ilk sayfasına döner.
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: _CurvedNavBar(
        currentIndex: navigationShell.currentIndex,
        onTap: _onTap,
      ),
    );
  }
}

class _CurvedNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _CurvedNavBar({required this.currentIndex, required this.onTap});

  static const double _barHeight = 64;
  static const double _buttonSize = 68;
  static const double _notchCenterY = 6; // çentik merkezinin bar üstüne uzaklığı
  static const double _topExtra = _buttonSize / 2 - _notchCenterY; // buton taşması

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final totalHeight = _topExtra + _barHeight + bottomInset;

    return SizedBox(
      height: totalHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Bar zemini (çentikli, gölgeli)
          Positioned.fill(
            top: _topExtra,
            child: CustomPaint(
              painter: _BarPainter(notchCenterY: _notchCenterY),
            ),
          ),

          // Sol / sağ sekmeler
          Positioned(
            top: _topExtra,
            left: 0,
            right: 0,
            height: _barHeight,
            child: Row(
              children: [
                Expanded(
                  child: _NavItem(
                    label: 'Ana Sayfa',
                    icon: Icons.home_outlined,
                    selectedIcon: Icons.home_rounded,
                    selected: currentIndex == 0,
                    onTap: () => onTap(0),
                  ),
                ),
                const SizedBox(width: 110), // ortadaki TARA butonu için boşluk
                Expanded(
                  child: _NavItem(
                    label: 'Profil',
                    icon: Icons.person_outline_rounded,
                    selectedIcon: Icons.person_rounded,
                    selected: currentIndex == 2,
                    onTap: () => onTap(2),
                  ),
                ),
              ],
            ),
          ),

          // Ortadaki TARA butonu
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Center(
              child: _ScanButton(
                size: _buttonSize,
                selected: currentIndex == 1,
                onTap: () => onTap(1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? _NavColors.primaryDark : _NavColors.inactive;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            scale: selected ? 1.1 : 1.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: Icon(selected ? selectedIcon : icon, size: 28, color: color),
          ),
          const SizedBox(height: 4),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
            child: Text(label),
          ),
        ],
      ),
    );
  }
}

class _ScanButton extends StatelessWidget {
  final double size;
  final bool selected;
  final VoidCallback onTap;

  const _ScanButton({
    required this.size,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: selected ? 1.06 : 1.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_NavColors.primary, _NavColors.primaryDark],
            ),
            boxShadow: [
              BoxShadow(
                color: _NavColors.primary.withValues(alpha: 0.40),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 30,
                height: 30,
                child: Stack(
                  alignment: Alignment.center,
                  children: const [
                    Icon(Icons.crop_free_rounded, size: 30, color: Colors.white),
                    Icon(
                      Icons.photo_camera_outlined,
                      size: 15,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'TARA',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Üstü yuvarlak köşeli, ortasında yumuşak çentik olan bar zemini.
class _BarPainter extends CustomPainter {
  final double notchCenterY;
  const _BarPainter({required this.notchCenterY});

  static const double _cornerRadius = 26;
  static const double _notchRadius = 40;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = notchCenterY;

    // Çentik dairesi üzerindeki teğet noktası (yatayla 35° aşağıda)
    const angle = 0.61; // ~35 derece
    final dx = _notchRadius * math.cos(angle);
    final dy = _notchRadius * math.sin(angle);
    final tangentL = Offset(cx - dx, cy + dy);
    final tangentR = Offset(cx + dx, cy + dy);
    const k = 14.0;
    final tx = math.sin(angle);
    final ty = math.cos(angle);

    final path = Path()
      ..moveTo(0, _cornerRadius)
      ..arcToPoint(
        const Offset(_cornerRadius, 0),
        radius: const Radius.circular(_cornerRadius),
      )
      ..lineTo(cx - 58, 0)
      ..cubicTo(
        cx - 44, 0,
        tangentL.dx - k * tx, tangentL.dy - k * ty,
        tangentL.dx, tangentL.dy,
      )
      ..arcToPoint(
        tangentR,
        radius: const Radius.circular(_notchRadius),
        clockwise: false,
      )
      ..cubicTo(
        tangentR.dx + k * tx, tangentR.dy - k * ty,
        cx + 44, 0,
        cx + 58, 0,
      )
      ..lineTo(w - _cornerRadius, 0)
      ..arcToPoint(
        Offset(w, _cornerRadius),
        radius: const Radius.circular(_cornerRadius),
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.35), 10, false);
    canvas.drawPath(path, Paint()..color = _NavColors.surface);
  }

  @override
  bool shouldRepaint(covariant _BarPainter old) =>
      old.notchCenterY != notchCenterY;
}
