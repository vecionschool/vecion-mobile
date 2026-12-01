import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../data/attendance_models.dart';
import '../data/attendance_repository.dart';

enum _Filter { all, present, absent, unmarked }

class MarkAttendanceScreen extends ConsumerStatefulWidget {
  final String classId;
  final String className;
  final String subjectId;
  final String subjectName;

  const MarkAttendanceScreen({
    super.key,
    required this.classId,
    required this.className,
    required this.subjectId,
    required this.subjectName,
  });

  @override
  ConsumerState<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends ConsumerState<MarkAttendanceScreen> {
  final String _today = DateFormat('yyyy-MM-dd').format(DateTime.now());
  final _searchController = TextEditingController();
  List<AttendanceRow>? _rows;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  _Filter _filter = _Filter.all;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await ref
          .read(attendanceRepositoryProvider)
          .getClassAttendance(widget.classId, _today, subjectId: widget.subjectId);
      if (mounted) setState(() => _rows = rows);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load the roster right now.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _setStatus(String studentId, AttendanceStatus status) {
    setState(() {
      _rows = _rows!
          .map((r) => r.studentId == studentId
              ? r.copyWith(status: r.status == status ? AttendanceStatus.unmarked : status)
              : r)
          .toList();
    });
  }

  void _markAllPresent() {
    setState(() {
      _rows = _rows!.map((r) => r.copyWith(status: AttendanceStatus.present)).toList();
    });
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    try {
      await ref.read(attendanceRepositoryProvider).markAttendance(
            classId: widget.classId,
            subjectId: widget.subjectId,
            date: _today,
            entries: _rows!,
          );
      if (mounted) {
        context.pushReplacement(
          Routes.attendanceSuccess,
          extra: {'className': widget.className, 'total': _rows!.length},
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save attendance. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  List<AttendanceRow> get _visibleRows {
    var rows = _rows ?? [];
    if (_query.trim().isNotEmpty) {
      final q = _query.trim().toLowerCase();
      rows = rows.where((r) => r.name.toLowerCase().contains(q) || r.admissionNumber.toLowerCase().contains(q)).toList();
    }
    switch (_filter) {
      case _Filter.all:
        return rows;
      case _Filter.present:
        return rows.where((r) => r.status == AttendanceStatus.present).toList();
      case _Filter.absent:
        return rows.where((r) => r.status == AttendanceStatus.absent).toList();
      case _Filter.unmarked:
        return rows.where((r) => r.status == AttendanceStatus.unmarked).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows ?? [];
    final presentCount = rows.where((r) => r.status == AttendanceStatus.present).length;
    final absentCount = rows.where((r) => r.status == AttendanceStatus.absent).length;
    final unmarkedCount = rows.where((r) => r.status == AttendanceStatus.unmarked).length;
    final progress = rows.isEmpty ? 0.0 : presentCount / rows.length;

    return Scaffold(
      appBar: AppHeaderBar(
        title: 'Mark Attendance',
        subtitle: '${widget.subjectName} · ${widget.className}',
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: kGreyColor)))
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(25, 16, 25, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (v) => setState(() => _query = v),
                              decoration: const InputDecoration(
                                hintText: 'Student name or admission no.',
                                prefixIcon: Icon(Icons.search),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: _markAllPresent,
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFF059669)),
                              foregroundColor: const Color(0xFF059669),
                            ),
                            child: const Text('Mark All Present', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 25),
                      child: Row(
                        children: [
                          _FilterChip(label: 'All (${rows.length})', selected: _filter == _Filter.all, onTap: () => setState(() => _filter = _Filter.all)),
                          const SizedBox(width: 8),
                          _FilterChip(label: 'Present ($presentCount)', selected: _filter == _Filter.present, onTap: () => setState(() => _filter = _Filter.present)),
                          const SizedBox(width: 8),
                          _FilterChip(label: 'Absent ($absentCount)', selected: _filter == _Filter.absent, onTap: () => setState(() => _filter = _Filter.absent)),
                          const SizedBox(width: 8),
                          _FilterChip(label: 'Unmarked ($unmarkedCount)', selected: _filter == _Filter.unmarked, onTap: () => setState(() => _filter = _Filter.unmarked)),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(25, 14, 25, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: Stack(
                                children: [
                                  Container(height: 8, color: const Color(0xFFE2E8F0)),
                                  FractionallySizedBox(
                                    widthFactor: progress,
                                    child: Container(
                                      height: 8,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(colors: [Theme.of(context).colorScheme.primary, const Color(0xFF059669)]),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text('$presentCount/${rows.length} present', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(25, 12, 25, 100),
                        itemCount: _visibleRows.length,
                        itemBuilder: (context, index) => _AttendanceRowTile(
                          row: _visibleRows[index],
                          onSetStatus: (s) => _setStatus(_visibleRows[index].studentId, s),
                        ),
                      ),
                    ),
                  ],
                ),
      bottomNavigationBar: (_loading || _error != null)
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 16),
                child: ElevatedButton(
                  onPressed: _saving ? null : _submit,
                  child: Text(_saving ? 'Submitting…' : 'Submit Attendance'),
                ),
              ),
            ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? Theme.of(context).colorScheme.primary : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: selected ? Colors.white : kGreyColor),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

class _AttendanceRowTile extends StatelessWidget {
  final AttendanceRow row;
  final ValueChanged<AttendanceStatus> onSetStatus;
  const _AttendanceRowTile({required this.row, required this.onSetStatus});

  @override
  Widget build(BuildContext context) {
    final isPresent = row.status == AttendanceStatus.present;
    final isAbsent = row.status == AttendanceStatus.absent;
    final borderColor = isPresent ? const Color(0xFF059669) : (isAbsent ? const Color(0xFFDC2626) : const Color(0xFFE2E8F0));
    final bgColor = isPresent ? const Color(0xFFECFDF5) : (isAbsent ? const Color(0xFFFEF2F2) : Colors.white);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          InitialsAvatar(name: row.name, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(row.admissionNumber, style: const TextStyle(color: kGreyColor, fontSize: 12)),
              ],
            ),
          ),
          _PillButton(label: 'Present', active: isPresent, activeColor: const Color(0xFF059669), onTap: () => onSetStatus(AttendanceStatus.present)),
          const SizedBox(width: 6),
          _PillButton(label: 'Absent', active: isAbsent, activeColor: const Color(0xFFDC2626), onTap: () => onSetStatus(AttendanceStatus.absent)),
        ],
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;
  const _PillButton({required this.label, required this.active, required this.activeColor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? activeColor : const Color(0xFFE2E8F0)),
        ),
        child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: active ? Colors.white : kGreyColor)),
      ),
    );
  }
}
