import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../cubits/shows/shows_cubit.dart';
import '../cubits/shows/shows_state.dart';
import '../models/show_model.dart';
import '../widgets/show_image_picker.dart';
import '../widgets/time_slots_editor.dart';

/// Screen for creating a new show or editing an existing one.
class ShowFormScreen extends StatefulWidget {
  final ShowModel? existingShow;
  final List<TimeSlotModel> initialSlots;

  const ShowFormScreen({
    super.key,
    this.existingShow,
    this.initialSlots = const [],
  });

  @override
  State<ShowFormScreen> createState() => _ShowFormScreenState();
}

class _ShowFormScreenState extends State<ShowFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late DateTime _selectedDate;
  late List<TimeSlotModel> _timeSlots;
  bool _isLoadingSlots = false;
  XFile? _pickedImage;
  String? _base64Image;

  bool get _isEditing => widget.existingShow != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingShow;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _descriptionController =
        TextEditingController(text: existing?.description ?? '');
    _selectedDate = existing?.showDate ?? DateTime.now();
    _timeSlots = List<TimeSlotModel>.from(
      widget.initialSlots.isNotEmpty
          ? widget.initialSlots
          : (existing?.timeSlots ?? const []),
    );
    if (_isEditing && _timeSlots.isEmpty) {
      _loadExistingSlots();
    }
  }

  Future<void> _loadExistingSlots() async {
    setState(() => _isLoadingSlots = true);
    try {
      final slots = await context
          .read<ShowsCubit>()
          .fetchShowTimeSlots(widget.existingShow!.id);
      if (!mounted) return;
      setState(() {
        _timeSlots = slots;
        _isLoadingSlots = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingSlots = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _onImagePicked(XFile image) async {
    final bytes = await image.readAsBytes();
    if (!mounted) return;
    setState(() {
      _pickedImage = image;
      _base64Image = base64Encode(bytes);
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final firstDate = DateTime(now.year, now.month, now.day);
    final initialDate =
        _selectedDate.isBefore(firstDate) ? firstDate : _selectedDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (!_isEditing && (_pickedImage == null || _base64Image == null)) {
      _showSnackBar('Please select or capture a show poster image.');
      return;
    }

    if (_timeSlots.isEmpty) {
      _showSnackBar('Please add at least 1 daily time slot.');
      return;
    }

    final cubit = context.read<ShowsCubit>();
    final bool success;

    if (_isEditing) {
      success = await cubit.updateShow(
        existingShow: widget.existingShow!,
        title: _titleController.text,
        description: _descriptionController.text,
        showDate: _selectedDate,
        timeSlots: _timeSlots,
        newImageBase64: _base64Image,
      );
    } else {
      success = await cubit.addShow(
        title: _titleController.text,
        description: _descriptionController.text,
        showDate: _selectedDate,
        imageBase64: _base64Image!,
        timeSlots: _timeSlots,
      );
    }

    if (success && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate =
        MaterialLocalizations.of(context).formatFullDate(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Show' : 'Add New Show'),
      ),
      body: BlocConsumer<ShowsCubit, ShowsState>(
        listenWhen: (previous, current) =>
            previous.errorMessage != current.errorMessage &&
            current.errorMessage != null,
        listener: (context, state) {
          _showSnackBar(state.errorMessage!);
        },
        builder: (context, state) {
          final isSubmitting = state.isSubmitting;

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ShowImagePicker(
                  initialImageBase64: widget.existingShow?.imageBase64,
                  enabled: !isSubmitting,
                  onImagePicked: _onImagePicked,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleController,
                  enabled: !isSubmitting,
                  decoration: const InputDecoration(
                    labelText: 'Show / Tournament Title',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a title';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  enabled: !isSubmitting,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a description';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  leading: const Icon(Icons.calendar_today),
                  title: const Text('Show Date'),
                  subtitle: Text(formattedDate),
                  trailing: const Icon(Icons.edit_calendar_outlined),
                  onTap: isSubmitting ? null : _pickDate,
                ),
                const SizedBox(height: 12),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Seats per Session',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.event_seat_outlined),
                  ),
                  child: const Text(
                    '${ShowModel.defaultTotalSeats} seats (fixed)',
                  ),
                ),
                const SizedBox(height: 16),
                if (_isLoadingSlots)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: LinearProgressIndicator(),
                  )
                else
                  TimeSlotsEditor(
                    slots: _timeSlots,
                    enabled: !isSubmitting,
                    onChanged: (updated) {
                      setState(() {
                        _timeSlots = updated;
                      });
                    },
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: isSubmitting ? null : _submit,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_isEditing ? 'Save Changes' : 'Create Show'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
