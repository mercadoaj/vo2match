import 'package:material_ui/material_ui.dart';

import '../../config/theme.dart';
import '../../data/report_reasons.dart';

/// Result of the report bottom sheet.
class ReportSubmission {
  const ReportSubmission({
    required this.reason,
    required this.details,
    required this.alsoBlock,
  });

  final String reason;
  final String details;
  final bool alsoBlock;
}

/// Modal sheet: pick a reason, optional details, optional also-block.
Future<ReportSubmission?> showReportSheet(
  BuildContext context, {
  required String displayName,
}) {
  return showModalBottomSheet<ReportSubmission>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Vo2Colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _ReportSheetBody(displayName: displayName),
  );
}

class _ReportSheetBody extends StatefulWidget {
  const _ReportSheetBody({required this.displayName});

  final String displayName;

  @override
  State<_ReportSheetBody> createState() => _ReportSheetBodyState();
}

class _ReportSheetBodyState extends State<_ReportSheetBody> {
  String? _reason;
  final _details = TextEditingController();
  bool _alsoBlock = true;
  bool _submitting = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _reason;
    if (reason == null) return;
    setState(() => _submitting = true);
    Navigator.of(context).pop(
      ReportSubmission(
        reason: reason,
        details: _details.text.trim(),
        alsoBlock: _alsoBlock,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Vo2Colors.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Report ${widget.displayName}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Reports are reviewed by the team. This does not notify them.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Vo2Colors.inkSoft,
                ),
          ),
          const SizedBox(height: 16),
          ...ReportReasons.all.map((reason) {
            final selected = _reason == reason;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: selected
                    ? Vo2Colors.heart.withValues(alpha: 0.08)
                    : Vo2Colors.cream,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _reason = reason),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          selected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: selected ? Vo2Colors.heart : Vo2Colors.inkSoft,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            reason,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          TextField(
            controller: _details,
            maxLength: 500,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Details (optional)',
              alignLabelWithHint: true,
            ),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Also block this person'),
            subtitle: const Text(
              'Hide them from Discover, Matches, and chat.',
            ),
            value: _alsoBlock,
            activeThumbColor: Vo2Colors.heart,
            onChanged: (v) => setState(() => _alsoBlock = v),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _reason == null || _submitting ? null : _submit,
            child: Text(_submitting ? 'Submitting…' : 'Submit report'),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}
