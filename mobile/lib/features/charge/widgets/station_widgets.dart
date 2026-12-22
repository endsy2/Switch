import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../core/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/cell_bar.dart';
import '../data/station.dart';

const _onDark = Color(0xFFBFE0CF);

String _status(Station s, AppLocalizations t) => s.free > 0
    ? t.stationFree(s.free, s.total)
    : s.waitMinutes > 0
    ? '${t.stationFull} · ${t.stationWait(s.waitMinutes)}'
    : t.stationFull;

/// Map pin that shows the station's real plugs: a lit cell is a free plug.
class StationPin extends StatelessWidget {
  const StationPin({super.key, required this.station, required this.selected, required this.onTap});
  final Station station;
  final bool selected;
  final VoidCallback onTap;

  static Size size({required bool selected}) => selected ? const Size(104, 56) : const Size(84, 48);

  @override
  Widget build(BuildContext context) {
    final s = station;
    final bg = selected ? AppColors.forest : Colors.white;
    return Semantics(
      button: true,
      selected: selected,
      label: '${s.name}, ${_status(s, AppLocalizations.of(context)!)}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: CustomPaint(
          painter: _PinPainter(bg),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(9, 8, 9, 16),
            child: Row(
              children: [
                Icon(
                  s.free > 0 ? Icons.bolt : Icons.block,
                  size: 18,
                  color: s.free == 0
                      ? (selected ? _onDark : AppColors.muted)
                      : (selected ? AppColors.mango : AppColors.green),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: CellBar(
                    filled: s.free,
                    total: s.total,
                    height: selected ? 20 : 16,
                    on: selected ? AppColors.mango : AppColors.greenBright,
                    off: selected ? const Color(0xFF2B6B55) : const Color(0xFFCBD3D0),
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

class _PinPainter extends CustomPainter {
  _PinPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const tail = 8.0;
    final x = size.width / 2, y = size.height - tail;
    final box = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width, y), const Radius.circular(12)),
      );
    final tip = Path()
      ..addPolygon([Offset(x - 9, y - 1), Offset(x, size.height), Offset(x + 9, y - 1)], true);
    final path = Path.combine(PathOperation.union, box, tip);
    canvas.drawShadow(path, const Color(0xFF06382A), 4, false);
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PinPainter old) => old.color != color;
}

/// One station in the swipeable deck. The selected card is inverted, like its pin.
class StationCard extends StatelessWidget {
  const StationCard({
    super.key,
    required this.station,
    required this.km,
    required this.selected,
    required this.onTap,
  });
  final Station station;
  final double km;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final s = station;
    final fg = selected ? Colors.white : AppColors.ink;
    final soft = selected ? _onDark : AppColors.muted;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.forest : Colors.white,
        elevation: 6,
        shadowColor: const Color(0x66063828),
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: fg),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${km.toStringAsFixed(1)} ${t.km}',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: fg),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    SizedBox(
                      width: 24.0 * s.total,
                      child: CellBar(
                        filled: s.free,
                        total: s.total,
                        height: 26,
                        on: selected ? AppColors.mango : AppColors.greenBright,
                        off: selected ? const Color(0xFF2B6B55) : const Color(0xFFCBD3D0),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _status(s, t),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: fg),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: formatCents(s.driverPriceCents),
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                color: selected ? AppColors.mango : AppColors.greenDark,
                              ),
                            ),
                            const TextSpan(text: '/kWh'),
                            if (s.discountPct > 0) ...[
                              const TextSpan(text: '  '),
                              TextSpan(
                                text: formatCents(s.priceCents),
                                style: TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                  decorationColor: soft,
                                ),
                              ),
                              TextSpan(
                                text: '  ${t.discount(s.discountPct)}',
                                style: TextStyle(fontWeight: FontWeight.w600, color: fg),
                              ),
                            ],
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, color: soft),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text(
                        '${s.dc ? 'DC' : 'AC'} ${s.powerKw} kW',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: soft),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
