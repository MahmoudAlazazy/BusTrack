import 'package:flutter/material.dart';

class ProfileGradientHeader extends StatelessWidget {
  const ProfileGradientHeader({
    required this.panelTop,
    required this.topInset,
    required this.child,
    this.showBack = false,
    super.key,
  });
  final double panelTop;
  final double topInset;
  final Widget child;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lighterPrimary = Color.lerp(scheme.primary, Colors.white, .22)!;
    return Stack(
      children: [
        Container(
          height: panelTop + 40,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [scheme.primary, lighterPrimary],
            ),
          ),
        ),
        _ProfileHeaderDecor(panelTop: panelTop, topInset: topInset),
        SafeArea(
          bottom: false,
          child: Stack(
            children: [
              SizedBox(width: double.infinity, child: child),
              if (showBack)
                PositionedDirectional(
                  start: 8,
                  top: 8,
                  child: IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    icon: const BackButtonIcon(),
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileHeaderDecor extends StatelessWidget {
  const _ProfileHeaderDecor({required this.panelTop, required this.topInset});
  final double panelTop;
  final double topInset;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      children: [
        _blob(-70, null, panelTop - 110, 210),
        _blob(null, -80, panelTop - 90, 190),
        _dot(24, topInset + 30, 4, .75),
        _dot(55, topInset + 46, 4, .65),
        _dot(82, topInset + 56, 5, .75),
        _dot(41, topInset + 74, 5, .7),
      ],
    ),
  );

  Widget _dot(double left, double top, double size, double alpha) => Positioned(
    left: left,
    top: top,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    ),
  );

  Widget _blob(double? left, double? right, double top, double size) =>
      Positioned(
        left: left,
        right: right,
        top: top,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: .08),
          ),
        ),
      );
}

class ProfileWhitePanel extends StatelessWidget {
  const ProfileWhitePanel({
    required this.panelTop,
    required this.child,
    super.key,
  });
  final double panelTop;
  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned(
    top: panelTop,
    left: 0,
    right: 0,
    bottom: 0,
    child: Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
        child: SafeArea(top: false, child: child),
      ),
    ),
  );
}
