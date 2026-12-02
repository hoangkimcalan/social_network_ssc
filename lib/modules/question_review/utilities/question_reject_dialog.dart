import 'package:flutter/material.dart';

import '../../../core/utilities/app_dialog_action_row.dart';
import 'question_review_labels.dart';

typedef QuestionRejectionResult = ({String code, String reason});

class QuestionRejectDialog extends StatefulWidget {
  const QuestionRejectDialog({super.key});

  @override
  State<QuestionRejectDialog> createState() => _QuestionRejectDialogState();
}

class _QuestionRejectDialogState extends State<QuestionRejectDialog> {
  static const List<String> _rejectionCodes = <String>[
    'DUPLICATE',
    'INCORRECT_ANSWER',
    'AMBIGUOUS_OR_INCOMPLETE',
    'OUT_OF_SCOPE',
    'LOW_QUALITY',
    'OTHER',
    'UNSPECIFIED',
  ];

  final TextEditingController _reasonController = TextEditingController();
  String _selectedCode = 'UNSPECIFIED';

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Từ chối câu hỏi đã chọn'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DropdownButtonFormField<String>(
              value: _selectedCode,
              isExpanded: true,
              menuMaxHeight: 360,
              decoration: const InputDecoration(labelText: 'Lý do từ chối'),
              items: _rejectionCodes
                  .map(
                    (code) => DropdownMenuItem<String>(
                      value: code,
                      child: Text(
                        QuestionReviewLabels.rejectionReason(code),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedCode = value);
                }
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reasonController,
              maxLength: 1000,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Lý do chi tiết (không bắt buộc)',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        AppDialogActionRow(
          cancelLabel: 'Hủy',
          actionLabel: 'Từ chối',
          onCancel: () => Navigator.of(context).pop(),
          onAction: () => Navigator.of(context).pop<QuestionRejectionResult>(
            (code: _selectedCode, reason: _reasonController.text.trim()),
          ),
        ),
      ],
    );
  }
}
