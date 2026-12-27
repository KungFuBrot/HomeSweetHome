/// Colours, theme and the small building blocks that all pages share.
library;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'texts.dart';

abstract final class Palette {
  static const background = Color(0xFF0A0C11);
  static const surface = Color(0xFF12151C);
  static const raised = Color(0xFF1A1E27);
  static const border = Color(0x17FFFFFF);
  static const text = Color(0xFFEEF0F6);
  static const muted = Color(0xFFA3ABBB);
  static const accent = Color(0xFF6FD9AC);
  static const tint = Color(0x266FD9AC);
  static const grid = Color(0xFF262B36);
  static const axis = Color(0xFF475062);

  /// Low, medium and high risk, and the family's own instalment. Checked for colour blindness
  /// against [surface]; the names always stand next to them all the same.
  static const risk = [Color(0xFF3987E5), Color(0xFFD08A10), Color(0xFFE34948), Color(0xFF199E70)];

  /// The same hues, light enough for text.
  static const riskText = [Color(0xFF8ABBF5), Color(0xFFF0BD5C), Color(0xFFF79A97), Color(0xFF6FD9AC)];
  static const contra = Color(0xFFE34948);
  static const warn = Color(0xFFF0BD5C);
}

ThemeData appTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: Palette.accent, brightness: Brightness.dark).copyWith(
    primary: Palette.accent,
    onPrimary: Palette.background,
    surface: Palette.background,
    onSurface: Palette.text,
    onSurfaceVariant: Palette.muted,
    outline: const Color(0x40FFFFFF),
    outlineVariant: Palette.border,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: Palette.background,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(color: Palette.text, fontSize: 20, fontWeight: FontWeight.w700),
    ),
    navigationBarTheme: const NavigationBarThemeData(backgroundColor: Palette.surface, indicatorColor: Color(0x336FD9AC)),
    dividerTheme: const DividerThemeData(color: Palette.border, space: 1, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Palette.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0x33FFFFFF)),
      ),
      helperMaxLines: 3,
      errorMaxLines: 3,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(64, 50), shape: shape, textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Palette.surface, showDragHandle: true),
    snackBarTheme: const SnackBarThemeData(backgroundColor: Palette.raised, contentTextStyle: TextStyle(color: Palette.text), behavior: SnackBarBehavior.floating),
  );
}

const mutedText = TextStyle(color: Palette.muted, fontSize: 14, height: 1.4);
const titleText = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.3);

/// A rounded surface; tappable if [onTap] is set.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(16), this.border});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? border;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: border ?? Palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: SizedBox(width: double.infinity, child: child)),
      ),
    ),
  );
}

/// Two to four views side by side, one of them active. Equal widths, large targets.
class Choice<T> extends StatelessWidget {
  const Choice({super.key, required this.selected, required this.options, required this.onChanged});

  final T selected;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: Palette.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: Palette.border)),
    child: Row(
      children: [
        for (final MapEntry(key: value, value: name) in options.entries)
          Expanded(
            child: Semantics(
              button: true,
              selected: value == selected,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  constraints: const BoxConstraints(minHeight: 40),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  decoration: BoxDecoration(color: value == selected ? Palette.accent : Colors.transparent, borderRadius: BorderRadius.circular(10)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      name,
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: value == selected ? Palette.background : Palette.muted),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Content of a sheet from below. The button always stays visible, and above the sheet
/// remains enough room to close it by tapping next to it.
class SheetBody extends StatelessWidget {
  const SheetBody({super.key, required this.child, required this.done});

  final Widget child;
  final String done;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.78),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: child)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(context), child: Text(done))),
        ),
      ],
    ),
  );
}

/// Heading of a section.
class Heading extends StatelessWidget {
  const Heading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Semantics(header: true, child: Text(text, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.2)));
}

/// Opens an address in the browser. Only https, also for addresses from downloaded data.
Future<void> openLink(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  final failed = Texts.of(context)('Der Link ließ sich nicht öffnen.', 'The link could not be opened.');
  final uri = Uri.tryParse(url);
  var opened = false;
  if (uri != null && uri.scheme == 'https') {
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Object {
      opened = false;
    }
  }
  if (!opened) messenger.showSnackBar(SnackBar(content: Text(failed)));
}

class LinkButton extends StatelessWidget {
  const LinkButton(this.text, this.url, {super.key});

  final String text, url;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
      onPressed: () => openLink(context, url),
      icon: const Icon(Icons.open_in_new, size: 18),
      label: Text(text),
    ),
  );
}

/// The app's sign: a house with a heart.
class HouseMark extends StatelessWidget {
  const HouseMark({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _HousePainter()));
}

/// The same drawing as web/icon.svg and the Android icon.
class _HousePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 32);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 32, 32), const Radius.circular(8)), Paint()..color = Palette.raised);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Palette.text;
    canvas
      ..drawPath(
        Path()
          ..moveTo(6, 15.4)
          ..lineTo(16, 6.8)
          ..lineTo(26, 15.4),
        line,
      )
      ..drawPath(
        Path()
          ..moveTo(9, 16)
          ..lineTo(9, 25)
          ..lineTo(23, 25)
          ..lineTo(23, 16),
        line,
      )
      ..drawPath(
        Path()
          ..moveTo(16, 22)
          ..cubicTo(13.6, 20.2, 12, 18.9, 12, 17)
          ..cubicTo(12, 14.6, 15, 14.2, 16, 16.2)
          ..cubicTo(17, 14.2, 20, 14.6, 20, 17)
          ..cubicTo(20, 18.9, 18.4, 20.2, 16, 22)
          ..close(),
        Paint()..color = Palette.accent,
      );
  }

  @override
  bool shouldRepaint(_HousePainter oldDelegate) => false;
}

/// An icon on a soft patch of its colour.
class IconPatch extends StatelessWidget {
  const IconPatch(this.icon, this.color, {super.key, this.size = 44});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(size * 0.28)),
      child: Icon(icon, color: color, size: size * 0.52),
    ),
  );
}

/// A small label, such as "Kostenlos".
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color = Palette.muted, this.icon});

  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(7)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
        Flexible(child: Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: color))),
      ],
    ),
  );
}

/// One of several filters in a row.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, required this.selected, required this.onTap, this.icon, this.leading, this.color = Palette.accent});

  final String text;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? leading;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? color : Palette.surface,
      shape: StadiumBorder(side: BorderSide(color: selected ? color : const Color(0x26FFFFFF))),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: EdgeInsets.fromLTRB(leading == null ? 13 : 5, 4, 14, 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 8)],
                if (icon != null) ...[Icon(icon, size: 18, color: selected ? Palette.background : color), const SizedBox(width: 7)],
                Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: selected ? Palette.background : Palette.text)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Filters side by side that can be pushed sideways.
class PillRow extends StatelessWidget {
  const PillRow({super.key, required this.children, this.controller});

  final List<Widget> children;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: controller,
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(children: [for (final (i, child) in children.indexed) Padding(padding: EdgeInsets.only(left: i == 0 ? 0 : 8), child: child)]),
  );
}

/// What to say when there is nothing to show.
class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key, required this.icon, required this.title, this.text, this.action, this.onAction});

  final IconData icon;
  final String title;
  final String? text, action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
    child: Column(
      children: [
        Icon(icon, size: 42, color: Palette.muted),
        const SizedBox(height: 12),
        Text(title, style: titleText, textAlign: TextAlign.center),
        if (text != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(text!, style: mutedText, textAlign: TextAlign.center)),
        if (action != null) Padding(padding: const EdgeInsets.only(top: 16), child: FilledButton(onPressed: onAction, child: Text(action!))),
      ],
    ),
  );
}

/// One point of a list, with its icon in front.
class IconLine extends StatelessWidget {
  const IconLine(this.text, {super.key, required this.icon, required this.color});

  final String text;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: 20, color: color)),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 14.5, height: 1.45))),
      ],
    ),
  );
}

/// Name on the left, value on the right.
class Fact extends StatelessWidget {
  const Fact(this.name, this.value, {super.key, this.strong = false, this.color, this.note});

  final String name, value;
  final String? note;
  final bool strong;
  final Color? color;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: TextStyle(fontSize: 14.5, height: 1.35, color: strong ? Palette.text : Palette.muted, fontWeight: strong ? FontWeight.w600 : FontWeight.w400)),
                if (note != null) Text(note!, style: const TextStyle(fontSize: 12.5, height: 1.35, color: Palette.muted)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(value, style: TextStyle(fontSize: strong ? 16.5 : 15, height: 1.3, fontWeight: strong ? FontWeight.w700 : FontWeight.w600, color: color, fontFeatures: const [FontFeature.tabularFigures()])),
        ],
      ),
    ),
  );
}

/// A small dot in the colour of a level of risk.
class RiskDot extends StatelessWidget {
  const RiskDot(this.risk, {super.key});

  final int risk;

  @override
  Widget build(BuildContext context) => Container(width: 10, height: 10, decoration: BoxDecoration(color: Palette.risk[risk], shape: BoxShape.circle));
}

/// A line that leads somewhere else.
class LinkRow extends StatelessWidget {
  const LinkRow({super.key, required this.icon, required this.title, this.text, this.trailing, this.color = Palette.accent, required this.onTap, this.external = false});

  final IconData icon;
  final String title;
  final String? text, trailing;
  final Color color;
  final VoidCallback onTap;

  /// Leaves the app.
  final bool external;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          IconPatch(icon, color, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, height: 1.3)),
                if (text != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(text!, style: const TextStyle(fontSize: 13.5, height: 1.35, color: Palette.muted))),
              ],
            ),
          ),
          if (trailing != null) Padding(padding: const EdgeInsets.only(left: 10), child: Text(trailing!, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]))),
          const SizedBox(width: 6),
          Icon(external ? Icons.open_in_new : Icons.chevron_right, size: external ? 18 : 22, color: Palette.muted),
        ],
      ),
    ),
  );
}

/// Several [LinkRow]s on one surface.
class RowPanel extends StatelessWidget {
  const RowPanel({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Panel(
    padding: EdgeInsets.zero,
    child: Column(children: [for (final (i, child) in children.indexed) ...[if (i > 0) const Divider(indent: 66), child]]),
  );
}

/// An explanation that opens on a tap.
class MoreText extends StatefulWidget {
  const MoreText(this.title, this.text, {super.key});

  final String title, text;

  @override
  State<MoreText> createState() => _MoreTextState();
}

class _MoreTextState extends State<MoreText> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        button: true,
        expanded: _open,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Text(widget.title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Palette.accent))),
                const SizedBox(width: 4),
                Icon(_open ? Icons.expand_less : Icons.expand_more, size: 20, color: Palette.accent),
              ],
            ),
          ),
        ),
      ),
      if (_open) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(widget.text, style: mutedText)),
    ],
  );
}
