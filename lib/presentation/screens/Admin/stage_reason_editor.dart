import 'package:flutter/material.dart';

/// إضافة ومسح أسباب نوع الـ Stage (حد أقصى 30 سبب، كل سبب 80 حرف)
class StageReasonsEditor extends StatefulWidget {
  final List<String> reasons;
  final ValueChanged<List<String>> onChanged;

  const StageReasonsEditor({
    super.key,
    required this.reasons,
    required this.onChanged,
  });

  @override
  State<StageReasonsEditor> createState() => _StageReasonsEditorState();
}

class _StageReasonsEditorState extends State<StageReasonsEditor> {
  final _controller = TextEditingController();

  void _add() {
    final text = _controller.text.trim();
    if (text.isEmpty || widget.reasons.length >= 30) return;
    if (!widget.reasons.contains(text)) {
      widget.onChanged([...widget.reasons, text]);
    }
    _controller.clear();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          maxLength: 80,
          onSubmitted: (_) => _add(),
          decoration: InputDecoration(
            labelText: 'Add reason',
            suffixIcon: IconButton(
              icon: const Icon(Icons.add),
              onPressed: _add,
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final reason in widget.reasons)
              InputChip(
                label: Text(reason),
                onDeleted:
                    () => widget.onChanged(
                      widget.reasons.where((r) => r != reason).toList(),
                    ),
              ),
          ],
        ),
      ],
    );
  }
}
