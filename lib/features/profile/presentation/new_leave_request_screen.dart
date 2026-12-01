import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../data/profile_repository.dart';

const List<(String, String)> _kLeaveTypes = [
  ('annual', 'Annual'),
  ('sick', 'Sick'),
  ('casual', 'Casual'),
  ('other', 'Other'),
];

class NewLeaveRequestScreen extends ConsumerStatefulWidget {
  const NewLeaveRequestScreen({super.key});

  @override
  ConsumerState<NewLeaveRequestScreen> createState() => _NewLeaveRequestScreenState();
}

class _NewLeaveRequestScreenState extends ConsumerState<NewLeaveRequestScreen> {
  final _reasonController = TextEditingController();
  String _leaveType = _kLeaveTypes.first.$1;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  int? get _durationDays {
    if (_startDate == null || _endDate == null) return null;
    final days = _endDate!.difference(_startDate!).inDays + 1;
    return days > 0 ? days : null;
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = (isStart ? _startDate : _endDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(picked)) _endDate = picked;
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _submit() async {
    if (_startDate == null || _endDate == null) {
      setState(() => _error = 'Start date and end date are required.');
      return;
    }
    if (_endDate!.isBefore(_startDate!)) {
      setState(() => _error = 'End date must be on or after start date.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    final isoFormat = DateFormat('yyyy-MM-dd');
    try {
      await ref.read(profileRepositoryProvider).submitLeaveRequest(
            leaveType: _leaveType,
            startDate: isoFormat.format(_startDate!),
            endDate: isoFormat.format(_endDate!),
            reason: _reasonController.text.trim(),
          );
      ref.invalidate(leaveRequestsProvider);
      if (mounted) context.pop();
    } catch (_) {
      setState(() {
        _submitting = false;
        _error = 'Could not submit this request. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('d MMM yyyy');

    return Scaffold(
      appBar: const AppHeaderBar(title: 'New Leave Request'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Leave Type', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _leaveType,
            items: _kLeaveTypes
                .map((t) => DropdownMenuItem(value: t.$1, child: Text(t.$2)))
                .toList(),
            onChanged: (value) => setState(() => _leaveType = value ?? _leaveType),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Start Date', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    _DateField(
                      label: _startDate == null ? 'Select date' : dateFormat.format(_startDate!),
                      onTap: () => _pickDate(isStart: true),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('End Date', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    _DateField(
                      label: _endDate == null ? 'Select date' : dateFormat.format(_endDate!),
                      onTap: () => _pickDate(isStart: false),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Duration (Days)', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Text(
              _durationDays != null ? '$_durationDays' : '—',
              style: const TextStyle(color: kGreyColor),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Reason', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: _reasonController,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Provide reason for leave...'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Submit Request'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _DateField({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: kGreyColor)),
            const Icon(Icons.calendar_today_outlined, size: 16, color: kGreyColor),
          ],
        ),
      ),
    );
  }
}
