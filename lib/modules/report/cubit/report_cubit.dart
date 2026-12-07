import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/report_models.dart';
import '../repository/report_repository.dart';
import 'report_state.dart';

class ReportCubit extends Cubit<ReportState> {
  ReportCubit(this._repository) : super(const ReportState());

  static const int maxEvidenceBytes = 5 * 1024 * 1024;
  final ReportRepository _repository;

  List<int>? _evidenceBytes;
  String? _evidenceFileName;

  void setEvidence({required List<int> bytes, required String fileName}) {
    final extension = fileName.split('.').last.toLowerCase();
    if (extension == 'gif') {
      emit(state.copyWith(
        status: ReportStatus.failure,
        message: 'Không hỗ trợ ảnh động GIF.',
      ));
      return;
    }
    if (bytes.isEmpty || bytes.length > maxEvidenceBytes) {
      emit(state.copyWith(
        status: ReportStatus.failure,
        message: 'Ảnh bằng chứng phải nhỏ hơn hoặc bằng 5 MiB.',
      ));
      return;
    }
    _evidenceBytes = bytes;
    _evidenceFileName = fileName;
    emit(state.copyWith(
      status: ReportStatus.initial,
      evidenceName: fileName,
      clearMessage: true,
    ));
  }

  void removeEvidence() {
    _evidenceBytes = null;
    _evidenceFileName = null;
    emit(state.copyWith(clearEvidence: true, clearMessage: true));
  }

  Future<void> submit({
    required ReportTargetType targetType,
    required int targetId,
    required ReportViolationType violationType,
    String? description,
  }) async {
    if (targetId <= 0) {
      emit(state.copyWith(
        status: ReportStatus.failure,
        message: 'Đối tượng báo cáo không hợp lệ.',
      ));
      return;
    }
    if ((description?.trim().length ?? 0) > 500) {
      emit(state.copyWith(
        status: ReportStatus.failure,
        message: 'Mô tả không được vượt quá 500 ký tự.',
      ));
      return;
    }
    emit(state.copyWith(
      status: ReportStatus.submitting,
      clearMessage: true,
    ));
    try {
      String? key;
      if (_evidenceBytes != null && _evidenceFileName != null) {
        key = await _repository.uploadEvidence(
          bytes: _evidenceBytes!,
          fileName: _evidenceFileName!,
        );
      }
      await _repository.createReport(
        targetType: targetType,
        targetId: targetId,
        violationType: violationType,
        description: description,
        evidenceKey: key,
      );
      emit(state.copyWith(
        status: ReportStatus.success,
        message: 'Đã gửi báo cáo. Cảm ơn bạn đã đóng góp.',
      ));
    } on ApiException catch (error) {
      emit(
          state.copyWith(status: ReportStatus.failure, message: error.message));
    } on Object {
      emit(state.copyWith(
        status: ReportStatus.failure,
        message: 'Không thể gửi báo cáo lúc này.',
      ));
    }
  }
}
