import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:homewalkers_app/data/data_sources/stages_api_service.dart';

mixin StageReasonsMixin<T extends StatefulWidget> on State<T> {
  Map<String, List<String>> reasonsByStage = {};
  List<String> selectedReasons = [];
  bool _reasonsLoaded = false;

  Future<void> loadStageReasons() async {
    try {
      final res = await StagesApiService().fetchStages();
      final data = res?.data;
      if (!mounted || data == null) return;
      setState(() {
        reasonsByStage = {
          for (final s in data)
            if (s.id != null) s.id!: s.stagetype?.reasons ?? <String>[],
        };
        _reasonsLoaded = true;
      });
    } catch (e) {
      log("stage reasons: $e");
    }
  }

  List<String> reasonsFor(String? stageId) =>
      (reasonsByStage[stageId] ?? const <String>[])
          .where((r) => r.trim().isNotEmpty) // شيل الفاضي
          .toList();

  /// بترجع false وتعرض تحذير لو مينفعش يكمل
  Future<bool> checkReasons(String? stageId) async {
    if (stageId == null) return true; // مفيش تغيير stage
    if (!_reasonsLoaded) await loadStageReasons();
    if (!mounted) return false;

    String? message;
    if (!_reasonsLoaded) {
      message = "Couldn't load stage reasons. Please try again.";
    } else if (reasonsFor(stageId).isNotEmpty && selectedReasons.isEmpty) {
      message = "Please choose at least one reason.";
    }
    if (message == null) return true;

    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text("Warning"),
            content: Text(message!),
          ),
    );
    return false;
  }
}
