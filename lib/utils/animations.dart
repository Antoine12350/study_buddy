import 'package:flutter/material.dart';

/// Custom page transitions for smooth navigation
class FadeSlidePageRoute<T> extends PageRoute<T> {
  FadeSlidePageRoute({
    required this.page,
    this.duration = const Duration(milliseconds: 400),
  });

  final Widget page;
  final Duration duration;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => duration;

  @override
  bool get opaque => false;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return page;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final tween = Tween(begin: const Offset(0.15, 0), end: Offset.zero);
    final fade = animation.drive(Tween(begin: 0.0, end: 1.0));

    return SlideTransition(
      position: animation.drive(tween),
      child: FadeTransition(opacity: fade, child: child),
    );
  }
}

/// Enhanced scale + fade transition
class ScaleFadePageRoute<T> extends PageRoute<T> {
  ScaleFadePageRoute({
    required this.page,
    this.duration = const Duration(milliseconds: 300),
  });

  final Widget page;
  final Duration duration;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => duration;

  @override
  bool get opaque => false;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return page;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final scale = animation.drive(Tween(begin: 0.85, end: 1.0));
    final fade = animation.drive(Tween(begin: 0.0, end: 1.0));

    return ScaleTransition(
      scale: scale,
      child: FadeTransition(opacity: fade, child: child),
    );
  }
}

/// Animated button with scale feedback
class AnimatedScaleButton extends StatefulWidget {
  const AnimatedScaleButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.scale = 0.95,
    this.duration = const Duration(milliseconds: 150),
  });

  final VoidCallback onPressed;
  final Widget child;
  final double scale;
  final Duration duration;

  @override
  State<AnimatedScaleButton> createState() => _AnimatedScaleButtonState();
}

class _AnimatedScaleButtonState extends State<AnimatedScaleButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: widget.duration, vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(_) {
    _controller.forward();
  }

  void _onTapUp(_) {
    _controller.reverse();
    widget.onPressed();
  }

  void _onTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: ScaleTransition(
        scale: Tween<double>(begin: 1, end: widget.scale).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
        ),
        child: widget.child,
      ),
    );
  }
}

/// Staggered list animation
class StaggeredListView extends StatelessWidget {
  const StaggeredListView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.staggerDelay = const Duration(milliseconds: 50),
    this.scrollPhysics = const BouncingScrollPhysics(),
  });

  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final Duration staggerDelay;
  final ScrollPhysics scrollPhysics;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: scrollPhysics,
      itemCount: itemCount,
      itemBuilder: (context, index) {
        return StaggeredListItem(
          delay: staggerDelay * index,
          child: itemBuilder(context, index),
        );
      },
    );
  }
}

/// Individual staggered item with fade + slide animation
class StaggeredListItem extends StatefulWidget {
  const StaggeredListItem({
    super.key,
    required this.child,
    required this.delay,
  });

  final Widget child;
  final Duration delay;

  @override
  State<StaggeredListItem> createState() => _StaggeredListItemState();
}

class _StaggeredListItemState extends State<StaggeredListItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.3, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    Future.delayed(widget.delay, () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(position: _slideAnimation, child: widget.child),
    );
  }
}

/// Loading skeleton for content placeholders
class SkeletonLoader extends StatefulWidget {
  const SkeletonLoader({
    super.key,
    this.width = double.infinity,
    this.height = 20,
    this.borderRadius = 8,
  });

  final double width;
  final double height;
  final double borderRadius;

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _controller.drive(Tween(begin: 0.3, end: 0.6)),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Colors.grey.shade300,
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
      ),
    );
  }
}

/// Animated progress indicator
class AnimatedProgressIndicator extends StatelessWidget {
  const AnimatedProgressIndicator({
    super.key,
    required this.value,
    this.duration = const Duration(milliseconds: 300),
  });

  final double value;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeInOut,
      builder: (context, animatedValue, _) {
        return LinearProgressIndicator(
          value: animatedValue.clamp(0, 1),
          minHeight: 4,
        );
      },
    );
  }
}

/// Shake animation for error feedback
class ShakeAnimation extends StatelessWidget {
  const ShakeAnimation({super.key, required this.child, required this.shake});

  final Widget child;
  final bool shake;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<Offset>(
      tween: shake
          ? Tween(begin: Offset.zero, end: const Offset(0.05, 0))
          : Tween(begin: const Offset(0.05, 0), end: Offset.zero),
      duration: const Duration(milliseconds: 400),
      curve: shake ? Curves.elasticIn : Curves.elasticOut,
      builder: (context, offset, _) {
        return Transform.translate(
          offset: Offset(offset.dx * 15, 0),
          child: child,
        );
      },
    );
  }
}

/// Bounce animation for attention
class BounceAnimation extends StatefulWidget {
  const BounceAnimation({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 600),
  });

  final Widget child;
  final Duration duration;

  @override
  State<BounceAnimation> createState() => _BounceAnimationState();
}

class _BounceAnimationState extends State<BounceAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: widget.duration, vsync: this)
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animation = Tween<double>(
      begin: 0,
      end: 10,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, -animation.value),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
