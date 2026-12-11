import 'package:material_ui/material_ui.dart';

class PillAppBar extends StatefulWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final bool titleCentered;

  const PillAppBar({
    super.key,
    required this.title,
    this.actions,
    this.titleCentered = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(72);

  @override
  State<PillAppBar> createState() => _PillAppBarState();
}

class _PillAppBarState extends State<PillAppBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const _palette = <Color>[
    Color(0xFFB71C1C),
    Color(0xFF1B5E20),
    Color(0xFFC9A227),
    Color(0xFF8B0000),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _lerpPalette(double t) {
    final scaled = t * _palette.length;
    final i = scaled.floor() % _palette.length;
    final j = (i + 1) % _palette.length;
    final f = scaled - scaled.floorToDouble();
    return Color.lerp(_palette[i], _palette[j], f)!;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final c1 = _lerpPalette(_controller.value);
            final c2 = _lerpPalette((_controller.value + 0.5) % 1.0);
            return Container(
              height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(
                  colors: [c1, c2],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  if (!widget.titleCentered)
                    Expanded(
                      child: Text(
                        widget.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    )
                  else
                    const Spacer(),
                  if (widget.titleCentered)
                    Text(
                      widget.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  if (widget.titleCentered) const Spacer(),
                  if (widget.actions != null) ...widget.actions!,
                  const SizedBox(width: 8),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}