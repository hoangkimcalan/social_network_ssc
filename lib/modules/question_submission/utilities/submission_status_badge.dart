import 'package:flutter/material.dart';

import '../../../core/utilities/question_status_badge.dart';

class SubmissionStatusBadge extends StatelessWidget {
  const SubmissionStatusBadge({required this.status, super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    return QuestionStatusBadge(status: status);
  }
}
