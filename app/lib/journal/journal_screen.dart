import 'package:flutter/material.dart' hide Card;

import '../l10n/app_localizations.dart';
import '../lab/lab_controller.dart';
import '../lab/progress.dart';
import '../lab/widgets/bits.dart';
import '../lab/widgets/painters.dart';
import '../lexikon/equation_view.dart';
import '../lexikon/notation.dart';

/// The lab journal (§6.7): pages fill themselves after each experiment and
/// discovery; the child may add a drawing. Everything stays on the device.
class JournalScreen extends StatelessWidget {
  const JournalScreen({super.key, required this.controller, required this.onSave});
  final LabController controller;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pages = controller.progress.journal.reversed.toList();
    return Scaffold(
      backgroundColor: const Color(0xFFF3E9D2),
      appBar: AppBar(
        title: Text(l.journal),
        backgroundColor: const Color(0xFF8D6E63),
        foregroundColor: Colors.white,
      ),
      body: pages.isEmpty
          ? Center(child: Text(l.journalEmpty, style: const TextStyle(fontSize: 20)))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: pages.length,
              itemBuilder: (context, i) =>
                  _Page(controller: controller, entry: pages[i], onSave: onSave),
            ),
    );
  }
}

class _Page extends StatefulWidget {
  const _Page({required this.controller, required this.entry, required this.onSave});
  final LabController controller;
  final JournalEntry entry;
  final VoidCallback onSave;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final e = widget.entry;
    final c = widget.controller;
    final content = c.content;
    final title = e.experiment == null
        ? l.journalDiscovery
        : tr(context, content.experiments[e.experiment]?.title ?? {'en': e.experiment!});
    final date = MaterialLocalizations.of(context).formatMediumDate(e.date);
    const ink = TextStyle(color: Color(0xFF3E2723), fontSize: 16);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(blurRadius: 4, color: Color(0x33000000))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(title, style: ink.copyWith(fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 8),
                    for (var i = 0; i < e.stars; i++)
                      const Icon(Icons.star, color: Color(0xFFFFB300), size: 20),
                    const Spacer(),
                    Text(date, style: ink),
                  ],
                ),
                if (e.bottles.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(l.journalMixed, style: ink.copyWith(fontWeight: FontWeight.w700)),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final b in e.bottles)
                        if (content.reagents[b] case final r?)
                          Chip(
                            avatar: SizedBox(
                              width: 16,
                              height: 22,
                              child: CustomPaint(
                                painter: BottlePainter(
                                  bottleColor(content, r),
                                  solid: bottleIsSolid(content, r),
                                ),
                              ),
                            ),
                            label: Text(tr(context, r.names)),
                          ),
                    ],
                  ),
                ],
                if (e.seen.isNotEmpty) ...[
                  Text(l.journalSeen, style: ink.copyWith(fontWeight: FontWeight.w700)),
                  Row(
                    children: [
                      for (final s in e.seen.take(6))
                        Padding(
                          padding: const EdgeInsets.all(2),
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF3D5A80),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: CustomPaint(size: const Size(48, 48), painter: FxIconPainter(s)),
                          ),
                        ),
                    ],
                  ),
                ],
                for (final key in e.reactions)
                  if (reactionOf(content, key) case (final r?, final reverse))
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: EquationView(
                        content: content,
                        reaction: r,
                        reverse: reverse,
                        level: c.progress.notation,
                        color: const Color(0xFF3E2723),
                        fontSize: 18,
                      ),
                    ),
                if (e.predicted != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        Text('${l.journalPredicted}: ', style: ink),
                        Text(fxLabel(l, e.predicted!), style: ink),
                        const SizedBox(width: 6),
                        Icon(
                          e.predictedRight ?? false ? Icons.check_circle : Icons.cancel,
                          color: e.predictedRight ?? false ? Colors.green : Colors.redAccent,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () async {
              final strokes = await Navigator.push<List<List<double>>>(
                context,
                MaterialPageRoute(builder: (_) => DrawingPage(initial: e.drawing)),
              );
              if (strokes == null) return;
              setState(() {
                e.drawing
                  ..clear()
                  ..addAll(strokes);
              });
              widget.onSave();
            },
            child: Container(
              width: 160,
              height: 120,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFBCAAA4), width: 2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: e.drawing.isEmpty
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.brush, color: Color(0xFF8D6E63), size: 36),
                        Text(l.journalDraw, style: ink),
                      ],
                    )
                  : CustomPaint(painter: StrokesPainter(e.drawing)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws strokes stored as x0, y0, x1, y1, … in 0–1.
class StrokesPainter extends CustomPainter {
  StrokesPainter(this.strokes, {this.color = const Color(0xFF1565C0)});
  final List<List<double>> strokes;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = size.shortestSide / 40 + 1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final s in strokes) {
      if (s.length < 2) continue;
      final path = Path()..moveTo(s[0] * size.width, s[1] * size.height);
      for (var i = 2; i + 1 < s.length; i += 2) {
        path.lineTo(s[i] * size.width, s[i + 1] * size.height);
      }
      if (s.length == 2) path.lineTo(s[0] * size.width + 0.5, s[1] * size.height);
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(StrokesPainter old) => true;
}

/// A full-screen drawing pad for one journal page.
class DrawingPage extends StatefulWidget {
  const DrawingPage({super.key, required this.initial});
  final List<List<double>> initial;

  @override
  State<DrawingPage> createState() => _DrawingPageState();
}

class _DrawingPageState extends State<DrawingPage> {
  late final List<List<double>> _strokes = [for (final s in widget.initial) List.of(s)];

  /// Keeps the save small: at most this many points per stroke.
  static const _maxPoints = 400;

  void _add(Offset p, Size size, {bool start = false}) {
    final x = (p.dx / size.width).clamp(0.0, 1.0), y = (p.dy / size.height).clamp(0.0, 1.0);
    setState(() {
      if (start || _strokes.isEmpty) _strokes.add([]);
      final s = _strokes.last;
      if (s.length < _maxPoints * 2) s.addAll([x, y]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF3E9D2),
      appBar: AppBar(
        title: Text(l.journalDraw),
        backgroundColor: const Color(0xFF8D6E63),
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: () => setState(_strokes.clear),
            child: Text(l.journalClear, style: const TextStyle(color: Colors.white)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _strokes),
            child: Text(l.journalDone),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: LayoutBuilder(
            builder: (context, box) {
              final size = Size(box.maxWidth, box.maxHeight);
              return GestureDetector(
                onPanStart: (d) => _add(d.localPosition, size, start: true),
                onPanUpdate: (d) => _add(d.localPosition, size),
                child: Container(
                  color: Colors.white,
                  child: CustomPaint(size: size, painter: StrokesPainter(_strokes)),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
