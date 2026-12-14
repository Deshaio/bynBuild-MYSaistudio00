import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'models.dart';
import 'theme.dart';

class Orb extends StatefulWidget {
  const Orb({super.key, this.size = 40, this.animate = false});
  final double size;
  final bool animate;
  @override
  State<Orb> createState() => _OrbState();
}

class _OrbState extends State<Orb> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 4));

  @override
  void initState() {
    super.initState();
    if (widget.animate) c.repeat(reverse: true);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, __) {
          final t = Curves.easeInOut.transform(c.value);
          final s = widget.size;
          return Container(
            width: s,
            height: s,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: const [Pal.accent, Pal.accent2],
                begin: Alignment(-1 + t, -1),
                end: Alignment(1 - t, 1),
              ),
              boxShadow: [
                BoxShadow(
                  color: Pal.accent.withValues(alpha: .35 + .2 * t),
                  blurRadius: s * (.3 + .3 * t),
                  spreadRadius: s * .02 * t,
                ),
              ],
            ),
            child: Icon(Icons.auto_awesome, size: s * .5, color: Colors.white.withValues(alpha: .95)),
          );
        },
      );
}

class Dots extends StatefulWidget {
  const Dots({super.key});
  @override
  State<Dots> createState() => _DotsState();
}

class _DotsState extends State<Dots> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
    ..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++)
            Builder(builder: (_) {
              final v = (math.sin(c.value * 2 * math.pi - i * 0.9) + 1) / 2;
              return Transform.translate(
                offset: Offset(0, -5 * v),
                child: Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Pal.accent.withValues(alpha: .35 + .65 * v),
                  ),
                ),
              );
            }),
        ]),
      );
}

/// Soft entrance animation. The choice is made once so the tree stays stable.
class Pop extends StatefulWidget {
  const Pop({super.key, required this.child, this.animate = true});
  final Widget child;
  final bool animate;
  @override
  State<Pop> createState() => _PopState();
}

class _PopState extends State<Pop> {
  late final bool anim = widget.animate;

  @override
  Widget build(BuildContext context) {
    if (!anim) return widget.child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      child: widget.child,
      builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 16 * (1 - v)), child: c)),
    );
  }
}

class AttTile extends StatelessWidget {
  const AttTile(this.a, {super.key, this.onRemove, this.size = 64});
  final Att a;
  final VoidCallback? onRemove;
  final int size;

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    final s = size.toDouble();
    final Widget body = a.image && a.bytes != null
        ? Image.memory(a.bytes!, width: s, height: s, fit: BoxFit.cover, cacheWidth: size * 2)
        : Container(
            width: s * 1.9,
            height: s,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            color: pal.surface2,
            child: Row(children: [
              Icon(a.pdf ? Icons.picture_as_pdf_outlined : Icons.description_outlined, color: Pal.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(a.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(color: pal.text, fontSize: 12)),
              ),
            ]),
          );
    return Stack(children: [
      ClipRRect(borderRadius: BorderRadius.circular(14), child: body),
      if (onRemove != null)
        PositionedDirectional(
          top: 3,
          end: 3,
          child: GestureDetector(
            onTap: onRemove,
            child: const CircleAvatar(radius: 10, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 13, color: Colors.white)),
          ),
        ),
    ]);
  }
}
