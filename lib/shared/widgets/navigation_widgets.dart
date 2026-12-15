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
  QuickAction? _highlighted;
  final Map<QuickAction, Rect> _quickTargets = {};
  @override
  void dispose() {
    _closeQuickActions();
    super.dispose();
  }

  void _closeQuickActions() {
    _quickOverlay?.remove();
    _quickOverlay = null;
    _highlighted = null;
  }

  void _openQuickActions(LongPressStartDetails details) {
    if (widget.onQuickAction == null) return;
    _closeQuickActions();
    FocusManager.instance.primaryFocus?.unfocus();
    final overlay = Overlay.of(context);
    final box = overlay.context.findRenderObject()! as RenderBox;
    final origin = box.globalToLocal(details.globalPosition);
    const offsets = [
      Offset(-125, -70),
      Offset(-50, -160),
      Offset(50, -160),
      Offset(125, -70),
    ];
    _quickTargets.clear();
    final safeTop = MediaQuery.paddingOf(context).top + 8;
    for (var i = 0; i < QuickAction.values.length; i++) {
      final center = origin + offsets[i];
      _quickTargets[QuickAction.values[i]] = Rect.fromLTWH(
        (center.dx - 46).clamp(8.0, box.size.width - 100),
        (center.dy - 42).clamp(safeTop, box.size.height - 92),
        92,
        84,
      );
    }
    _quickOverlay = OverlayEntry(
      builder: (context) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: _closeQuickActions,
              child: ColoredBox(color: Colors.black.withValues(alpha: 0.12)),
            ),
          ),
          for (final action in QuickAction.values)
            Positioned.fromRect(
              rect: _quickTargets[action]!,
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                clipBehavior: Clip.antiAlias,
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomLeft,
                      end: Alignment.topRight,
                      colors: [
                        const Color(0xFF183D27).withValues(
                          alpha: _highlighted == action ? 0.55 : 0.25,
                        ),
                        const Color(
                          0xFF183D27,
                        ).withValues(alpha: _highlighted == action ? 1 : 0.9),
                      ],
                    ),
                    border: _highlighted == action
                        ? Border.all(color: Colors.white.withValues(alpha: 0.7))
                        : null,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Semantics(
                    label: action.label,
                    button: true,
                    selected: _highlighted == action,
                    child: InkWell(
                      key: ValueKey('quick-action-${action.name}'),
                      onTap: () => _runQuickAction(action),
                      child: Center(
                        child: Icon(action.icon, size: 32, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    overlay.insert(_quickOverlay!);
    HapticFeedback.selectionClick();
  }

  void _moveQuickAction(LongPressMoveUpdateDetails details) {
    if (_quickOverlay == null) return;
    final box = Overlay.of(context).context.findRenderObject()! as RenderBox;
    final point = box.globalToLocal(details.globalPosition);
    QuickAction? selected;
    for (final entry in _quickTargets.entries) {
      if (entry.value.contains(point)) selected = entry.key;
    }
    if (selected == _highlighted) return;
    _highlighted = selected;
    _quickOverlay?.markNeedsBuild();
    if (selected != null) HapticFeedback.selectionClick();
  }

  void _runQuickAction(QuickAction? action) {
    _closeQuickActions();
    if (action != null) widget.onQuickAction?.call(action);
  }

  @override
  void reassemble() {
    super.reassemble();
    _closeQuickActions();
  }

  static const _items = [
    _BottomNavItem(
      icon: Icons.home,
      selectedIcon: Icons.home,
      label: 'Dashboard',
      color: appBrand,
    ),
    _BottomNavItem(
      icon: Icons.groups,
      selectedIcon: Icons.groups,
      label: 'Kontakty',
      color: Color(0xFF2374AB),
    ),
    _BottomNavItem(
      icon: Icons.search,
      selectedIcon: Icons.search,
      label: 'Szukaj',
    ),
    _BottomNavItem(
      icon: Icons.near_me,
      selectedIcon: Icons.near_me,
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
  contact('Dodaj kontakt', Icons.person_add_alt_1),
  voice('Nagraj głosówkę', Icons.mic_none),
  reminder('Dodaj przypomnienie', Icons.notification_add_outlined);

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
        icon: const Icon(Icons.add, semanticLabel: 'Dodaj kontakt'),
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

class _AvatarImage extends StatelessWidget {
  const _AvatarImage({required this.path});
  final String path;
  @override
  Widget build(BuildContext context) {
    if (kIsWeb)
      return Image.network(
        path,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
      );
    return Image.file(
      File(path),
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
    );
  }
}
