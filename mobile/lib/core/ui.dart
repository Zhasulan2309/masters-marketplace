import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// Карточка/кнопка с откликом на нажатие: лёгкое сжатие и волна. Размер в раскладке не меняется
/// (масштабируется только отрисовка), поэтому соседние элементы не дёргаются.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.radius = Radii.lg,
    this.scale = 0.975,
    this.haptic = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final double scale;
  final bool haptic;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final animate = !reduceMotion(context);
    return AnimatedScale(
      scale: _down && animate ? widget.scale : 1,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(widget.radius),
          onHighlightChanged: (v) => setState(() => _down = v),
          onTap: widget.onTap == null
              ? null
              : () {
                  if (widget.haptic) HapticFeedback.selectionClick();
                  widget.onTap!();
                },
          child: widget.child,
        ),
      ),
    );
  }
}

/// Плавное появление снизу. Элементы списка получают растущую задержку (каскад),
/// но не больше потолка, чтобы длинный список не «ехал» секундами.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0, this.dy = 0.06});
  final Widget child;
  final int index;
  final double dy;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Motion.slow);
  late final Animation<double> _curve = CurvedAnimation(parent: _c, curve: Motion.enter);

  @override
  void initState() {
    super.initState();
    final delay = Duration(milliseconds: (widget.index * 55).clamp(0, 330));
    Future.delayed(delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return widget.child;
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween(begin: Offset(0, widget.dy), end: Offset.zero).animate(_curve),
        child: widget.child,
      ),
    );
  }
}

/// Бегущий блик по скелетону: показывает «грузится» без прыжков раскладки.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (reduceMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (_, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (rect) {
          final x = rect.width * (_c.value * 3 - 1);
          return LinearGradient(
            colors: [p.surfaceAlt, p.border.withValues(alpha: 0.5), p.surfaceAlt],
            stops: const [0.2, 0.5, 0.8],
          ).createShader(Rect.fromLTWH(x - rect.width, 0, rect.width * 2, rect.height));
        },
        child: child,
      ),
    );
  }
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height = 14, this.radius = 8});
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: context.palette.surfaceAlt, borderRadius: BorderRadius.circular(radius)),
      );
}

/// Скелетон карточки списка (мастер или заявка).
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.scheme.surface,
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(color: context.palette.border),
        ),
        child: const Row(children: [
          SkeletonBox(width: 56, height: 56, radius: 28),
          SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SkeletonBox(width: 150, height: 16),
              SizedBox(height: 10),
              SkeletonBox(width: 100),
              SizedBox(height: 10),
              SkeletonBox(width: 190, height: 12),
            ]),
          ),
        ]),
      );
}

class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 5});
  final int count;

  @override
  Widget build(BuildContext context) => Shimmer(
        child: Column(children: [for (var i = 0; i < count; i++) const SkeletonCard()]),
      );
}

/// Аватар с градиентом: цвет выбирается по имени, поэтому у одного мастера он всегда один и тот же.
class GradientAvatar extends StatelessWidget {
  const GradientAvatar(this.name, {super.key, this.radius = 28, this.heroTag});
  final String name;
  final double radius;
  final String? heroTag;

  static const _pairs = [
    [Color(0xFF2563EB), Color(0xFF7C3AED)],
    [Color(0xFF0891B2), Color(0xFF2563EB)],
    [Color(0xFFEA580C), Color(0xFFDB2777)],
    [Color(0xFF16A34A), Color(0xFF0891B2)],
    [Color(0xFF7C3AED), Color(0xFFDB2777)],
    [Color(0xFFCA8A04), Color(0xFFEA580C)],
  ];

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
    final colors = _pairs[name.codeUnits.fold<int>(0, (a, b) => a + b) % _pairs.length];
    final avatar = Container(
      width: radius * 2,
      height: radius * 2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Text(
        initial,
        style: TextStyle(color: Colors.white, fontSize: radius * 0.85, fontWeight: FontWeight.w700),
      ),
    );
    return heroTag == null ? avatar : Hero(tag: heroTag!, child: avatar);
  }
}

/// Плашка со значком и текстом: рейтинг, статус, «проверен».
class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.icon, required this.fg, required this.bg});
  final String label;
  final IconData? icon;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(30)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
          Text(label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle, this.action});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: FadeSlideIn(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(color: context.scheme.primaryContainer, shape: BoxShape.circle),
                child: Icon(icon, size: 40, color: context.scheme.primary),
              ),
              const SizedBox(height: 20),
              Text(title, style: context.text.titleMedium, textAlign: TextAlign.center),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(subtitle!, style: TextStyle(color: context.palette.muted), textAlign: TextAlign.center),
              ],
              if (action != null) ...[const SizedBox(height: 20), action!],
            ]),
          ),
        ),
      );
}

/// Иконка услуги по slug категории.
IconData categoryIcon(String? slug) => switch (slug) {
      'plumber' => Icons.plumbing_rounded,
      'electrician' => Icons.electrical_services_rounded,
      'finishing' => Icons.format_paint_rounded,
      'appliance-repair' => Icons.home_repair_service_rounded,
      _ => Icons.handyman_rounded,
    };
