import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config.dart';
import 'l10n/app_localizations.dart';

/// Asks a sum a young child is unlikely to solve; links out only after it
/// (§13: everything that leaves the app is behind the parental gate).
Future<bool> parentalGate(BuildContext context, {math.Random? random}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => _GateDialog(random: random ?? math.Random()),
  );
  return ok ?? false;
}

class _GateDialog extends StatefulWidget {
  const _GateDialog({required this.random});
  final math.Random random;

  @override
  State<_GateDialog> createState() => _GateDialogState();
}

class _GateDialogState extends State<_GateDialog> {
  final _text = TextEditingController();
  bool _wrong = false;
  late int _a, _b;

  @override
  void initState() {
    super.initState();
    _next();
  }

  /// Two digits times one (beyond the times table of a 9–11 year old,
  /// docs/kids-category.md); a wrong answer gets a new question.
  void _next() {
    _a = 12 + widget.random.nextInt(87);
    _b = 3 + widget.random.nextInt(7);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _check() {
    if (int.tryParse(_text.text.trim()) == _a * _b) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _wrong = true;
        _text.clear();
        _next();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.gateTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l.gateQuestion(_a, _b)),
          TextField(
            controller: _text,
            keyboardType: TextInputType.number,
            autofocus: true,
            onSubmitted: (_) => _check(),
            decoration: InputDecoration(errorText: _wrong ? l.gateWrong : null),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.close)),
        FilledButton(onPressed: _check, child: Text(l.gateOk)),
      ],
    );
  }
}

/// The prefilled e-mail of "Did you find a mistake?" (DECISIONS §2.4).
Uri feedbackUri({
  required String itemId,
  required int contentVersion,
  required String lang,
  required int notation,
  required String subject,
}) {
  final body = [
    'id: $itemId',
    'content_version: $contentVersion',
    'app: ${AppConfig.appVersion}',
    'lang: $lang',
    'notation: $notation',
    '',
    '',
  ].join('\n');
  return Uri.parse(
    'mailto:${AppConfig.feedbackEmail}'
    '?subject=${Uri.encodeComponent('$subject: $itemId')}'
    '&body=${Uri.encodeComponent(body)}',
  );
}

/// Gate, then open the mail client. Nothing is sent by the app.
Future<void> reportMistake(
  BuildContext context, {
  required String itemId,
  required int contentVersion,
  required int notation,
}) async {
  final l = AppLocalizations.of(context);
  final lang = Localizations.localeOf(context).languageCode;
  if (!await parentalGate(context)) return;
  await launchUrl(
    feedbackUri(
      itemId: itemId,
      contentVersion: contentVersion,
      lang: lang,
      notation: notation,
      subject: l.feedbackSubject,
    ),
  );
}
