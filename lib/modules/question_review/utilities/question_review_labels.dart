abstract final class QuestionReviewLabels {
  static const Map<String, String> rejectionReasons = <String, String>{
    'DUPLICATE': 'Câu hỏi bị trùng lặp',
    'INCORRECT_ANSWER': 'Đáp án không chính xác',
    'AMBIGUOUS_OR_INCOMPLETE': 'Câu hỏi mơ hồ hoặc chưa đầy đủ',
    'OUT_OF_SCOPE': 'Ngoài phạm vi môn học',
    'LOW_QUALITY': 'Chất lượng câu hỏi thấp',
    'OTHER': 'Lý do khác',
    'UNSPECIFIED': 'Chưa xác định',
    'AUTO_REJECTED_ON_COMPLETION': 'Tự động từ chối khi chốt phiên',
  };

  static String rejectionReason(String code) => rejectionReasons[code] ?? code;
}
