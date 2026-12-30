import 'package:material_ui/material_ui.dart';

const ivory = Color(0xfff8f7f3);
const ink = Color(0xff252624);
const muted = Color(0xff787b75);
const yellow = Color(0xfff4da89);
const stone = Color(0xfff0efe9);
const line = Color(0xffe8e6df);
const mint = Color(0xffdceee5);
const white = Colors.white;

TextStyle type(double size, {bool bold = false, Color color = ink}) =>
    TextStyle(
      fontSize: size,
      fontFamily: "NotoSansKR",
      fontVariations: [FontVariation.weight(bold ? 750 : 400)],
      height: 1.4,
      color: color,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
    );

BoxDecoration box({
  Color color = white,
  double radius = 16,
  bool border = false,
}) => BoxDecoration(
  color: color,
  borderRadius: BorderRadius.circular(radius),
  border: border ? Border.all(color: line) : null,
);

Widget gap(double h) => SizedBox(height: h);
Widget badge(String label, {Color color = yellow}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
  decoration: box(color: color, radius: 24),
  child: Text(label, style: type(11, bold: true)),
);

Widget action(
  String label,
  VoidCallback? tap, {
  Color color = yellow,
  IconData? icon,
}) {
  final small = color == stone;
  return SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: tap,
      style: FilledButton.styleFrom(
        minimumSize: Size(0, small ? 44 : 52),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: ink,
        backgroundColor: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(small ? 12 : 16),
          side: color == white
              ? const BorderSide(color: line)
              : BorderSide.none,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 19),
            const SizedBox(width: 12),
          ],
          Flexible(
            child: Text(label, style: type(small ? 13 : 15, bold: true)),
          ),
        ],
      ),
    ),
  );
}

InputDecoration fieldStyle(
  String hint, {
  String? error,
  Widget? trailing,
  Widget? leading,
}) {
  OutlineInputBorder border(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: c),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: type(13, color: muted),
    errorText: error,
    filled: true,
    fillColor: white,
    isDense: true,
    enabledBorder: border(line),
    focusedBorder: border(const Color(0xffac8219)),
    border: border(line),
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    suffixIcon: trailing,
    prefixIcon: leading,
  );
}

void notice(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String detail,
  String ok,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ivory,
        title: Text(title, style: type(19, bold: true)),
        content: Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ok),
          ),
        ],
      ),
    ) ??
    false;

Future<T?> open<T>(BuildContext context, Widget page) =>
    Navigator.push<T>(context, MaterialPageRoute(builder: (_) => page));

class Frame extends StatelessWidget {
  const Frame({
    super.key,
    this.title,
    this.trailing,
    this.footer,
    this.bottom = 34,
    required this.children,
    this.controller,
    this.shared = false,
  });
  final String? title;
  final Widget? trailing, footer;
  final List<Widget> children;
  final double bottom;
  final ScrollController? controller;
  final bool shared;
  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!keyboard) ...[
                    gap(22),
                    if (!shared)
                      Text('SADARI / MOBILE', style: type(11, color: muted)),
                    if (title != null) ...[
                      gap(5),
                      SizedBox(
                        height: 48,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                tooltip: '뒤로',
                                padding: EdgeInsets.zero,
                                alignment: Alignment.centerLeft,
                                onPressed: () => Navigator.maybePop(context),
                                icon: const Icon(
                                  Icons.arrow_back_ios_new,
                                  size: 17,
                                ),
                              ),
                            ),
                            Text(title!, style: type(16, bold: true)),
                            if (trailing != null)
                              Align(
                                alignment: Alignment.centerRight,
                                child: trailing,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ] else
                    gap(8),
                  Expanded(
                    child: ListView(
                      controller: controller,
                      padding: EdgeInsets.zero,
                      children: children,
                    ),
                  ),
                  if (footer != null &&
                      (!keyboard ||
                          MediaQuery.sizeOf(context).height -
                                  MediaQuery.viewInsetsOf(context).bottom >
                              260)) ...[
                    gap(8),
                    footer!,
                    gap(keyboard ? 8 : bottom),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

List<Widget> heading(String title, String subtitle, {double size = 23}) => [
  gap(6),
  Text(title, style: type(size, bold: true)),
  gap(8),
  Text(subtitle, style: type(12, color: muted)),
];
