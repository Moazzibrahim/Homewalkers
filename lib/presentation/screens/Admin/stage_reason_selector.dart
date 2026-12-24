import 'package:flutter/material.dart';

/// Chips اختيار متعدد (فورم الكومنت + فلتر الليدز)
class StageReasonsSelector extends StatelessWidget {
  final List<String> options;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;
  final int? maxSelected; // 15 في فورم الكومنت

  const StageReasonsSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.maxSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) return const SizedBox.shrink();
    final full = maxSelected != null && selected.length >= maxSelected!;

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final reason in options)
          FilterChip(
            label: Text(reason),
            selected: selected.contains(reason),
            onSelected:
                full && !selected.contains(reason)
                    ? null
                    : (value) => onChanged(
                      value
                          ? [...selected, reason]
                          : selected.where((r) => r != reason).toList(),
                    ),
          ),
      ],
    );
  }
}
