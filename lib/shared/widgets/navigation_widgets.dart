part of '../../main.dart';

class _DoorkaLogo extends StatelessWidget {
  const _DoorkaLogo({required this.height, this.width, this.semanticsLabel});

  final double height;
  final double? width;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticsLabel ?? 'Doorka',
    image: true,
    child: SizedBox(
      height: height,
      width: width ?? height,

      child: Image.asset(
        'assets/images/logo/doorka-3d.png',
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
    ),
  );
}

class BottomNavBar extends StatefulWidget {
  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.onAddContact,
    this.onQuickAction,
  });
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onAddContact;
  final ValueChanged<QuickAction>? onQuickAction;
  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> {
  OverlayEntry? _quickOverlay;

  @override
  void dispose() {
    _closeQuickActions();
    super.dispose();
  }

  void _closeQuickActions() {
    _quickOverlay?.remove();
    _quickOverlay = null;
  }

  @override
  void reassemble() {
    super.reassemble();
    _closeQuickActions();
  }

  static const _items = [
    _BottomNavItem(
      icon: DoorkaIcons.home,
      selectedIcon: DoorkaIcons.home,
      label: 'Dashboard',
      color: appBrand,
    ),
    _BottomNavItem(
      icon: DoorkaIcons.groups,
      selectedIcon: DoorkaIcons.groups,
      label: 'Kontakty',
      color: Color(0xFF2374AB),
    ),
    _BottomNavItem(
      icon: DoorkaIcons.search,
      selectedIcon: DoorkaIcons.search,
      label: 'Szukaj',
    ),
    _BottomNavItem(
      icon: DoorkaIcons.near_me,
      selectedIcon: DoorkaIcons.near_me,
      label: 'Trasy',
      color: Color(0xFF4DB6AC),
    ),
  ];
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
      child: SizedBox(
        height: 66,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 8,
              bottom: 8,
              child: CustomPaint(
                foregroundPainter: const _MenuGradientBorder(),
                child: Material(
                  color: context.appColors.surface,
                  shape: const StadiumBorder(),
                ),
              ),
            ),
            ClipPath(
              clipper: const _BottomMenuContentClipper(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: LayoutBuilder(
                  builder: (context, constraints) => SizedBox(
                    height: 66,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      children: [
                        for (var position = 0; position < 5; position++)
                          SizedBox(
                            key: ValueKey('bottom-nav-slot-$position'),
                            width: constraints.maxWidth / 5,
                            child: switch (position) {
                              0 => _BottomNavButton(
                                item: _items[0],
                                selected: widget.currentIndex == 0,
                                onTap: () => widget.onDestinationSelected(0),
                              ),
                              1 => _BottomNavButton(
                                item: _items[1],
                                selected: widget.currentIndex == 1,
                                onTap: () => widget.onDestinationSelected(1),
                              ),
                              2 => _AddContactActionButton(
                                onPressed: widget.onAddContact,
                              ),
                              3 => _BottomNavButton(
                                item: _items[2],
                                selected: widget.currentIndex == 2,
                                onTap: () => widget.onDestinationSelected(2),
                              ),
                              _ => _BottomNavButton(
                                item: _items[3],
                                selected: widget.currentIndex == 3,
                                onTap: () => widget.onDestinationSelected(3),
                              ),
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

enum QuickAction {
  contact('Dodaj kontakt', DoorkaIcons.person_add_alt_1),
  voice('Nagraj głosówkę', DoorkaIcons.mic_none),
  reminder('Dodaj przypomnienie', DoorkaIcons.notification_add_outlined);

  const QuickAction(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _AddContactActionButton extends StatelessWidget {
  const _AddContactActionButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: IconButton(
        key: const ValueKey('bottom-add-contact'),
        tooltip: 'Dodaj kontakt',
        onPressed: onPressed,
        constraints: const BoxConstraints.tightFor(width: 41, height: 41),
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          minimumSize: const Size(41, 41),
          maximumSize: const Size(41, 41),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          backgroundColor: context.appColors.brand,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        iconSize: 30,
        icon: const Icon(DoorkaIcons.add, semanticLabel: 'Dodaj kontakt'),
      ),
    );
  }
}

class _MenuGradientBorder extends CustomPainter {
  const _MenuGradientBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          Radius.circular(size.height / 2),
        ),
      );
    final metric = path.computeMetrics().first;
    const borderYellow = Color(0xFFF4D56A);
    const stops = [0.0, 0.09, 0.21, 0.36, 0.43, 0.58, 0.72, 0.87, 1.0];
    const colors = [
      appBrand,
      borderYellow,
      appBrand,
      appBrand,
      borderYellow,
      appBrand,
      borderYellow,
      appBrand,
      appBrand,
    ];

    Color colorAt(double position) {
      final wrapped = ((position % 1) + 1) % 1;
      for (var i = 0; i < stops.length - 1; i++) {
        if (wrapped <= stops[i + 1]) {
          final t = (wrapped - stops[i]) / (stops[i + 1] - stops[i]);
          return Color.lerp(colors[i], colors[i + 1], t)!;
        }
      }
      return colors.last;
    }

    void drawWrappedSegment(double start, double span, Color color) {
      final normalizedStart =
          ((start % metric.length) + metric.length) % metric.length;
      final end = normalizedStart + span;
      final segment = Path();
      if (end <= metric.length) {
        segment.addPath(metric.extractPath(normalizedStart, end), Offset.zero);
      } else {
        segment.addPath(
          metric.extractPath(normalizedStart, metric.length),
          Offset.zero,
        );
        segment.addPath(
          metric.extractPath(0, end - metric.length),
          Offset.zero,
        );
      }
      canvas.drawPath(
        segment,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = color,
      );
    }

    const segmentCount = 160;
    final segmentLength = metric.length / segmentCount;
    const movement = 0.0;
    for (var i = 0; i < segmentCount; i++) {
      final start = segmentLength * i;
      final midpoint = (start + segmentLength / 2 - movement) / metric.length;
      drawWrappedSegment(start - 0.15, segmentLength + 0.3, colorAt(midpoint));
    }
  }

  @override
  bool shouldRepaint(_MenuGradientBorder oldDelegate) => false;
}

class _BottomNavItem {
  const _BottomNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.color,
  });
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final Color? color;
}

class _BottomMenuContentClipper extends CustomClipper<Path> {
  const _BottomMenuContentClipper();

  @override
  Path getClip(Size size) => const StadiumBorder().getOuterPath(
    Rect.fromLTWH(0, 8, size.width, size.height - 16),
  );

  @override
  bool shouldReclip(_BottomMenuContentClipper oldClipper) => false;
}

class _BottomNavButton extends StatelessWidget {
  const _BottomNavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });
  final _BottomNavItem item;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final color = item.color == appBrand
        ? context.appColors.brand
        : item.color ??
              (selected
                  ? context.appColors.brand
                  : context.appColors.textSecondary);
    return InkWell(
      borderRadius: BorderRadius.circular(appRadius),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      onTap: onTap,
      child: SizedBox(
        height: 48,
        child: Tooltip(
          triggerMode: TooltipTriggerMode.manual,
          message: item.label == 'Konto' ? 'Konto i ustawienia' : item.label,
          child: Center(
            child: SizedBox(
              width: 42,
              height: 42,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Positioned(
                    top: -8,
                    left: -8,
                    width: 58,
                    height: 58,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? context.appColors.textPrimary.withValues(
                                alpha: 0.08,
                              )
                            : Colors.transparent,
                      ),
                    ),
                  ),
                  Icon(
                    selected ? item.selectedIcon : item.icon,
                    size: appIconSize,
                    color: color,
                    semanticLabel: item.label == 'Konto'
                        ? 'Konto i ustawienia'
                        : item.label,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
