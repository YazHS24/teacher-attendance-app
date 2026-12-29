import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../models/attendance_models.dart';
import '../../state/attendance_controller.dart';
import '../../utils/attendance_calculator.dart';
import 'status_badge.dart';

/// Displays a confirmation popup before permanently deleting an item.
Future<bool> showDeleteConfirmationDialog({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Delete',
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: Color(0xFFDC2626),
          size: 32,
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          message,
          style: const TextStyle(fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}

class AttendanceDetailSheet extends StatefulWidget {
  const AttendanceDetailSheet({
    super.key,
    required this.controller,
    required this.teacher,
    required this.date,
    this.existingRecord,
  });

  final AttendanceController controller;
  final Teacher teacher;
  final DateTime date;
  final AttendanceRecord? existingRecord;

  @override
  State<AttendanceDetailSheet> createState() => _AttendanceDetailSheetState();
}

class _AttendanceDetailSheetState extends State<AttendanceDetailSheet> {
  late AttendanceStatus _selectedStatus;
  late TextEditingController _checkInCtrl;
  late TextEditingController _checkOutCtrl;
  late TextEditingController _remarksCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.existingRecord?.status ?? AttendanceStatus.present;
    _checkInCtrl = TextEditingController(
      text: widget.existingRecord?.checkInTime ??
          (_selectedStatus.countsAsPresence ? '08:30' : ''),
    );
    _checkOutCtrl = TextEditingController(
      text: widget.existingRecord?.checkOutTime ??
          (_selectedStatus.countsAsPresence ? '15:30' : ''),
    );
    _remarksCtrl = TextEditingController(
      text: widget.existingRecord?.remarks ?? '',
    );
  }

  @override
  void dispose() {
    _checkInCtrl.dispose();
    _checkOutCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime(TextEditingController target) async {
    final initial = _parseTime(target.text) ?? const TimeOfDay(hour: 8, minute: 30);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      final hh = picked.hour.toString().padLeft(2, '0');
      final mm = picked.minute.toString().padLeft(2, '0');
      target.text = '$hh:$mm';
    }
  }

  TimeOfDay? _parseTime(String raw) {
    final parts = raw.trim().split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return TimeOfDay(hour: h, minute: m);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.controller.markAttendance(
        teacher: widget.teacher,
        date: widget.date,
        status: _selectedStatus,
        checkInTime: _checkInCtrl.text.trim(),
        checkOutTime: _checkOutCtrl.text.trim(),
        remarks: _remarksCtrl.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _clear() async {
    setState(() => _saving = true);
    try {
      await widget.controller.clearAttendance(widget.teacher, widget.date);
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final dateText = DateFormat('EEEE, d MMM yyyy').format(widget.date);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.navyPrimary.withValues(alpha: 0.1),
                  child: Text(
                    widget.teacher.initials,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.teacher.fullName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${widget.teacher.employeeCode} · $dateText',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Attendance Status',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AttendanceStatus.values.map((status) {
                final selected = _selectedStatus == status;
                return ChoiceChip(
                  selected: selected,
                  label: Text('${status.shortCode} · ${status.label}'),
                  selectedColor: status.color.withValues(alpha: 0.18),
                  side: BorderSide(
                    color: selected ? status.color : AppColors.cardBorder,
                  ),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: selected ? status.color : AppColors.textPrimary,
                  ),
                  onSelected: (_) {
                    setState(() {
                      _selectedStatus = status;
                      if (!status.countsAsPresence) {
                        _checkInCtrl.clear();
                        _checkOutCtrl.clear();
                      } else if (_checkInCtrl.text.isEmpty) {
                        _checkInCtrl.text = '08:30';
                        _checkOutCtrl.text = '15:30';
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _checkInCtrl,
                    readOnly: true,
                    onTap: () => _pickTime(_checkInCtrl),
                    decoration: const InputDecoration(
                      labelText: 'Check-In Time',
                      hintText: '08:30',
                      prefixIcon: Icon(Icons.login_rounded, size: 18),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _checkOutCtrl,
                    readOnly: true,
                    onTap: () => _pickTime(_checkOutCtrl),
                    decoration: const InputDecoration(
                      labelText: 'Check-Out Time',
                      hintText: '15:30',
                      prefixIcon: Icon(Icons.logout_rounded, size: 18),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _remarksCtrl,
              maxLength: 250,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Remarks / Leave Note (Optional)',
                hintText: 'e.g., District science seminar, late due to rain...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                if (widget.existingRecord != null) ...[
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _clear,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Clear'),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: const Text('Save Entry'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class TeacherFormSheet extends StatefulWidget {
  const TeacherFormSheet({
    super.key,
    required this.controller,
    this.existingTeacher,
  });

  final AttendanceController controller;
  final Teacher? existingTeacher;

  @override
  State<TeacherFormSheet> createState() => _TeacherFormSheetState();
}

class _TeacherFormSheetState extends State<TeacherFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _codeCtrl;
  late TextEditingController _nameCtrl;
  late TextEditingController _deptCtrl;
  late TextEditingController _desigCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _phoneCtrl;
  late DateTime _joiningDate;
  bool _saving = false;

  static const _suggestedDepts = [
    'Mathematics',
    'Science',
    'English',
    'Social Studies',
    'Computer Science',
    'Languages',
    'Arts & Sports',
  ];

  @override
  void initState() {
    super.initState();
    final t = widget.existingTeacher;
    final nextNum = widget.controller.allTeachers.length + 101;
    _codeCtrl = TextEditingController(text: t?.employeeCode ?? 'TCH-$nextNum');
    _nameCtrl = TextEditingController(text: t?.fullName ?? '');
    _deptCtrl = TextEditingController(text: t?.department ?? 'Mathematics');
    _desigCtrl = TextEditingController(text: t?.designation ?? 'Teacher');
    _emailCtrl = TextEditingController(text: t?.email ?? '');
    _phoneCtrl = TextEditingController(text: t?.phone ?? '');
    _joiningDate = t != null
        ? AttendanceCalculator.parseDateKey(t.joiningDate)
        : (widget.controller.activeYear?.startDateTime ?? DateTime.now());
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    _deptCtrl.dispose();
    _desigCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickJoiningDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _joiningDate,
      firstDate: DateTime(1990),
      lastDate: DateTime(2040),
    );
    if (picked != null) {
      setState(() => _joiningDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.controller.saveTeacher(
        existingId: widget.existingTeacher?.id,
        employeeCode: _codeCtrl.text,
        fullName: _nameCtrl.text,
        department: _deptCtrl.text,
        designation: _desigCtrl.text,
        email: _emailCtrl.text,
        phone: _phoneCtrl.text,
        joiningDate: AttendanceCalculator.formatDateKey(_joiningDate),
        isActive: widget.existingTeacher?.isActive ?? true,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save teacher: $err')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEdit = widget.existingTeacher != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEdit ? 'Edit Teacher Profile' : 'Add Teacher to Roster',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 125,
                    child: TextFormField(
                      controller: _codeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Staff ID *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Full Name *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _deptCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Department *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _suggestedDepts
                    .map(
                      (d) => ActionChip(
                        label: Text(d, style: const TextStyle(fontSize: 11.5)),
                        onPressed: () => setState(() => _deptCtrl.text = d),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _desigCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Designation',
                        hintText: 'e.g. Senior PGT',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: _pickJoiningDate,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Joining Date',
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(Icons.calendar_today, size: 18),
                        ),
                        child: Text(
                          DateFormat('dd MMM yyyy').format(_joiningDate),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email (Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Phone (Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(isEdit ? 'Update Teacher' : 'Save Teacher'),
                ),
              ),
              if (isEdit) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFDC2626),
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                    ),
                    onPressed: _saving
                        ? null
                        : () async {
                            final teacher = widget.existingTeacher!;
                            final confirmed = await showDeleteConfirmationDialog(
                              context: context,
                              title: 'Delete Teacher?',
                              message:
                                  'Permanently delete ${teacher.fullName} (${teacher.employeeCode}) and all of their attendance records across every academic year? This action cannot be undone.',
                              confirmLabel: 'Delete Teacher',
                            );
                            if (!confirmed || !context.mounted) return;
                            setState(() => _saving = true);
                            try {
                              await widget.controller.deleteTeacher(teacher);
                              if (context.mounted) {
                                Navigator.of(context).pop(true);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Deleted ${teacher.fullName}.'),
                                  ),
                                );
                              }
                            } catch (err) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content:
                                        Text('Could not delete teacher: $err'),
                                  ),
                                );
                              }
                            } finally {
                              if (mounted) setState(() => _saving = false);
                            }
                          },
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Delete Teacher'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class AcademicYearFormSheet extends StatefulWidget {
  const AcademicYearFormSheet({
    super.key,
    required this.controller,
    this.existingYear,
  });

  final AttendanceController controller;
  final AcademicYear? existingYear;

  @override
  State<AcademicYearFormSheet> createState() => _AcademicYearFormSheetState();
}

class _AcademicYearFormSheetState extends State<AcademicYearFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _schoolCtrl;
  late TextEditingController _labelCtrl;
  late DateTime _startDate;
  late DateTime _endDate;
  late Set<int> _workingDays;
  late int _clQuota;
  late int _mlQuota;
  late int _elQuota;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final y = widget.existingYear;
    final now = DateTime.now();
    final defaultStartYear = now.month >= 4 ? now.year : now.year - 1;
    _schoolCtrl = TextEditingController(
      text: y?.schoolName ??
          widget.controller.activeYear?.schoolName ??
          'Greenwood High School',
    );
    _labelCtrl = TextEditingController(
      text: y?.label ??
          '$defaultStartYear-${((defaultStartYear + 1) % 100).toString().padLeft(2, '0')}',
    );
    _startDate = y?.startDateTime ?? DateTime(defaultStartYear, 4, 1);
    _endDate = y?.endDateTime ?? DateTime(defaultStartYear + 1, 3, 31);
    _workingDays = (y?.workingDays ?? const [1, 2, 3, 4, 5, 6]).toSet();
    _clQuota = y?.casualLeaveQuota ?? 12;
    _mlQuota = y?.medicalLeaveQuota ?? 10;
    _elQuota = y?.earnedLeaveQuota ?? 15;
  }

  @override
  void dispose() {
    _schoolCtrl.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  void _applyPreset(String preset) {
    final now = DateTime.now();
    if (preset == 'apr_mar') {
      final y = now.month >= 4 ? now.year : now.year - 1;
      setState(() {
        _startDate = DateTime(y, 4, 1);
        _endDate = DateTime(y + 1, 3, 31);
        _labelCtrl.text = '$y-${((y + 1) % 100).toString().padLeft(2, '0')}';
      });
    } else if (preset == 'jan_dec') {
      final y = now.year;
      setState(() {
        _startDate = DateTime(y, 1, 1);
        _endDate = DateTime(y, 12, 31);
        _labelCtrl.text = '$y';
      });
    } else if (preset == 'aug_jul') {
      final y = now.month >= 8 ? now.year : now.year - 1;
      setState(() {
        _startDate = DateTime(y, 8, 1);
        _endDate = DateTime(y + 1, 7, 31);
        _labelCtrl.text = '$y-${((y + 1) % 100).toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2015),
      lastDate: DateTime(2045),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_endDate.isBefore(_startDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End date must be after start date.')),
      );
      return;
    }
    if (_workingDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one working weekday.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await widget.controller.saveAcademicYear(
        existingId: widget.existingYear?.id,
        schoolName: _schoolCtrl.text,
        label: _labelCtrl.text,
        startDate: AttendanceCalculator.formatDateKey(_startDate),
        endDate: AttendanceCalculator.formatDateKey(_endDate),
        workingDays: _workingDays.toList()..sort(),
        casualLeaveQuota: _clQuota,
        medicalLeaveQuota: _mlQuota,
        earnedLeaveQuota: _elQuota,
        setAsActive: true,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save academic year: $err')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    const weekdays = [
      (1, 'Mon'),
      (2, 'Tue'),
      (3, 'Wed'),
      (4, 'Thu'),
      (5, 'Fri'),
      (6, 'Sat'),
      (7, 'Sun'),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existingYear == null
                          ? 'Configure Academic Year'
                          : 'Edit Academic Year',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _schoolCtrl,
                decoration: const InputDecoration(
                  labelText: 'School / Institution Name *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _labelCtrl,
                decoration: const InputDecoration(
                  labelText: 'Academic Year Label *',
                  hintText: 'e.g., 2026-27 or 2026',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: const Text('Apr – Mar'),
                    onPressed: () => _applyPreset('apr_mar'),
                  ),
                  ActionChip(
                    label: const Text('Jan – Dec'),
                    onPressed: () => _applyPreset('jan_dec'),
                  ),
                  ActionChip(
                    label: const Text('Aug – Jul'),
                    onPressed: () => _applyPreset('aug_jul'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickDate(true),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Start Date',
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(Icons.calendar_today, size: 17),
                        ),
                        child: Text(DateFormat('dd MMM yyyy').format(_startDate)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickDate(false),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'End Date',
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(Icons.calendar_today, size: 17),
                        ),
                        child: Text(DateFormat('dd MMM yyyy').format(_endDate)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Regular Working Days',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: weekdays.map((day) {
                  final selected = _workingDays.contains(day.$1);
                  return FilterChip(
                    label: Text(day.$2),
                    selected: selected,
                    onSelected: (val) {
                      setState(() {
                        if (val) {
                          _workingDays.add(day.$1);
                        } else {
                          _workingDays.remove(day.$1);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Annual Leave Quotas per Teacher',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (_clQuota > 0 || _mlQuota > 0 || _elQuota > 0)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () async {
                        final confirmed = await showDeleteConfirmationDialog(
                          context: context,
                          title: 'Clear Leave Quotas?',
                          message:
                              'Reset Casual Leave (CL), Medical Leave (ML), and Earned Leave (EL) quotas to 0 for this academic year? Tap "Save Academic Year" afterward to apply.',
                          confirmLabel: 'Clear Quotas',
                        );
                        if (confirmed && mounted) {
                          setState(() {
                            _clQuota = 0;
                            _mlQuota = 0;
                            _elQuota = 0;
                          });
                        }
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 16),
                      label: const Text(
                        'Clear Quotas',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              _QuotaStepperRow(
                label: 'Casual Leave (CL)',
                value: _clQuota,
                onChanged: (v) => setState(() => _clQuota = v),
              ),
              _QuotaStepperRow(
                label: 'Medical Leave (ML)',
                value: _mlQuota,
                onChanged: (v) => setState(() => _mlQuota = v),
              ),
              _QuotaStepperRow(
                label: 'Earned Leave (EL)',
                value: _elQuota,
                onChanged: (v) => setState(() => _elQuota = v),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check),
                  label: const Text('Save Academic Year'),
                ),
              ),
              if (widget.existingYear != null) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFDC2626),
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                    ),
                    onPressed: _saving
                        ? null
                        : () async {
                            final year = widget.existingYear!;
                            final confirmed = await showDeleteConfirmationDialog(
                              context: context,
                              title: 'Delete Academic Year & Quotas?',
                              message:
                                  'Permanently delete "${year.schoolName} · ${year.label}", its leave quotas (CL ${year.casualLeaveQuota}, ML ${year.medicalLeaveQuota}, EL ${year.earnedLeaveQuota}), holidays, and all attendance records for this year? This action cannot be undone.',
                              confirmLabel: 'Delete Year',
                            );
                            if (!confirmed || !context.mounted) return;
                            setState(() => _saving = true);
                            try {
                              await widget.controller.deleteAcademicYear(year);
                              if (context.mounted) {
                                Navigator.of(context).pop(true);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Deleted academic year ${year.label}.',
                                    ),
                                  ),
                                );
                              }
                            } catch (err) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Could not delete academic year: $err',
                                    ),
                                  ),
                                );
                              }
                            } finally {
                              if (mounted) setState(() => _saving = false);
                            }
                          },
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Delete Year & Quotas'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _QuotaStepperRow extends StatelessWidget {
  const _QuotaStepperRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
          ),
        ),
        IconButton(
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        SizedBox(
          width: 34,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
        ),
        IconButton(
          onPressed: value < 60 ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}

class HolidayFormSheet extends StatefulWidget {
  const HolidayFormSheet({
    super.key,
    required this.controller,
    this.initialDate,
  });

  final AttendanceController controller;
  final DateTime? initialDate;

  @override
  State<HolidayFormSheet> createState() => _HolidayFormSheetState();
}

class _HolidayFormSheetState extends State<HolidayFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late DateTime _date;
  HolidayType _type = HolidayType.public;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _date = widget.initialDate ?? widget.controller.selectedDate;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final year = widget.controller.activeYear;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: year?.startDateTime ?? DateTime(2020),
      lastDate: year?.endDateTime ?? DateTime(2035),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.controller.saveHoliday(
        date: _date,
        name: _nameCtrl.text,
        type: _type,
      );
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Add Holiday / Break',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Holiday Date',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today, size: 18),
                  ),
                  child: Text(DateFormat('EEEE, d MMM yyyy').format(_date)),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Occasion / Holiday Name *',
                  hintText: 'e.g., Independence Day, Winter Break',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: HolidayType.values.map((t) {
                  return ChoiceChip(
                    label: Text(t.label),
                    selected: _type == t,
                    onSelected: (_) => setState(() => _type = t),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: const Icon(Icons.event_available),
                  label: const Text('Save Holiday'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
