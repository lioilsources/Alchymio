import 'package:chem_content/chem_content.dart';
import 'package:flutter/material.dart' hide Card;

import 'l10n/app_localizations.dart';

/// Settings → Corrections (DECISIONS §2.4): the content changelog, so a
/// parent or teacher sees mistakes get fixed.
class CorrectionsScreen extends StatelessWidget {
  const CorrectionsScreen({super.key, required this.entries});
  final List<ChangelogEntry> entries;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF263238),
      appBar: AppBar(title: Text(l.corrections), backgroundColor: const Color(0xFF263238)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(l.correctionsIntro, style: const TextStyle(color: Colors.white70, fontSize: 17)),
          const SizedBox(height: 12),
          for (final e in entries)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF37474F),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${l.contentVersion(e.version)} · ${e.date}',
                    style: const TextStyle(
                      color: Color(0xFFFFE066),
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(e.what, style: const TextStyle(color: Colors.white, fontSize: 16)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
