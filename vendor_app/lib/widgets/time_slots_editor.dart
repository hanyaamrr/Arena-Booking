import 'package:flutter/material.dart';

import '../models/show_model.dart';

/// Editor widget for managing 1 to 5 daily time slots for a show.
class TimeSlotsEditor extends StatelessWidget {
  final List<TimeSlotModel> slots;
  final ValueChanged<List<TimeSlotModel>> onChanged;
  final bool enabled;

  const TimeSlotsEditor({
    super.key,
    required this.slots,
    required this.onChanged,
    this.enabled = true,
  });

  Future<void> _showAddSlotDialog(BuildContext context) async {
    final controller = TextEditingController();
    final label = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add Time Slot'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Session label',
                  hintText: 'e.g. 10:00 AM Matinee',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () async {
                    final picked = await showTimePicker(
                      context: dialogContext,
                      initialTime: TimeOfDay.now(),
                    );
                    if (picked != null && dialogContext.mounted) {
                      controller.text = picked.format(dialogContext);
                    }
                  },
                  icon: const Icon(Icons.access_time),
                  label: const Text('Pick time'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final text = controller.text.trim();
                if (text.isEmpty) return;
                Navigator.of(dialogContext).pop(text);
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    if (label == null || label.isEmpty) return;

    final newSlot = TimeSlotModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      label: label,
    );
    onChanged([...slots, newSlot]);
  }

  void _removeSlot(int index) {
    final updated = List<TimeSlotModel>.from(slots)..removeAt(index);
    onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final canAddMore = enabled && slots.length < ShowModel.maxTimeSlots;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Daily Time Slots (${slots.length}/${ShowModel.maxTimeSlots})',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            TextButton.icon(
              onPressed: canAddMore ? () => _showAddSlotDialog(context) : null,
              icon: const Icon(Icons.add),
              label: const Text('Add Slot'),
            ),
          ],
        ),
        if (slots.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Add at least 1 time slot (maximum ${ShowModel.maxTimeSlots}).',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: slots.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (context, index) {
              final slot = slots[index];
              return Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.schedule),
                  title: Text(slot.label),
                  subtitle: slot.bookedSeats.isNotEmpty
                      ? Text('${slot.bookedSeats.length} booked')
                      : null,
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Remove slot',
                    onPressed: enabled ? () => _removeSlot(index) : null,
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
