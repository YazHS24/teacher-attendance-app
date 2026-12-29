import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/attendance_models.dart';
import '../services/attendance_repository.dart';
import '../utils/attendance_calculator.dart';

class AttendanceController extends ChangeNotifier {
  AttendanceController(this._repository) {
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _selectedMonth = DateTime(now.year, now.month, 1);
    _currentUser = _repository.currentUser;
    _authSub = _repository.authStateChanges().listen(_onAuthChanged);
    if (_currentUser != null) {
      _subscribeOwnerStreams(_currentUser!.uid);
    }
  }

  final AttendanceRepository _repository;

  StreamSubscription<AuthSessionUser?>? _authSub;
  StreamSubscription<List<AcademicYear>>? _yearsSub;
  StreamSubscription<List<Teacher>>? _teachersSub;
  StreamSubscription<List<AttendanceRecord>>? _recordsSub;
  StreamSubscription<List<Holiday>>? _holidaysSub;

  AuthSessionUser? _currentUser;
  bool _isAuthBusy = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<AcademicYear> _academicYears = [];
  String? _selectedYearId;
  List<Teacher> _teachers = [];
  List<AttendanceRecord> _yearRecords = [];
  List<Holiday> _yearHolidays = [];

  late DateTime _selectedDate;
  late DateTime _selectedMonth;
  String _searchQuery = '';
  String _selectedDepartment = 'All';
  bool _showArchivedTeachers = false;

  AuthSessionUser? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;
  bool get isAuthBusy => _isAuthBusy;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  List<AcademicYear> get academicYears => List.unmodifiable(_academicYears);
  List<Teacher> get allTeachers => List.unmodifiable(_teachers);
  List<Teacher> get activeTeachers =>
      _teachers.where((t) => t.isActive).toList(growable: false);
  List<AttendanceRecord> get yearRecords => List.unmodifiable(_yearRecords);
  List<Holiday> get yearHolidays => List.unmodifiable(_yearHolidays);

  DateTime get selectedDate => _selectedDate;
  DateTime get selectedMonth => _selectedMonth;
  String get searchQuery => _searchQuery;
  String get selectedDepartment => _selectedDepartment;
  bool get showArchivedTeachers => _showArchivedTeachers;

  AcademicYear? get activeYear {
    if (_academicYears.isEmpty) return null;
    if (_selectedYearId != null) {
      for (final y in _academicYears) {
        if (y.id == _selectedYearId) return y;
      }
    }
    for (final y in _academicYears) {
      if (y.isActive) return y;
    }
    return _academicYears.first;
  }

  List<String> get departments {
    final set = <String>{'All'};
    for (final t in _teachers) {
      if (t.department.trim().isNotEmpty) {
        set.add(t.department.trim());
      }
    }
    return set.toList();
  }

  List<Teacher> get filteredActiveTeachers {
    final q = _searchQuery.trim().toLowerCase();
    return activeTeachers.where((t) {
      if (_selectedDepartment != 'All' &&
          t.department.trim() != _selectedDepartment) {
        return false;
      }
      if (q.isEmpty) return true;
      return t.fullName.toLowerCase().contains(q) ||
          t.employeeCode.toLowerCase().contains(q) ||
          t.department.toLowerCase().contains(q) ||
          t.designation.toLowerCase().contains(q);
    }).toList();
  }

  List<Teacher> get filteredRosterTeachers {
    final q = _searchQuery.trim().toLowerCase();
    return _teachers.where((t) {
      if (!_showArchivedTeachers && !t.isActive) return false;
      if (_selectedDepartment != 'All' &&
          t.department.trim() != _selectedDepartment) {
        return false;
      }
      if (q.isEmpty) return true;
      return t.fullName.toLowerCase().contains(q) ||
          t.employeeCode.toLowerCase().contains(q) ||
          t.department.toLowerCase().contains(q) ||
          t.designation.toLowerCase().contains(q);
    }).toList();
  }

  Map<String, AttendanceRecord> get recordsForSelectedDate {
    final key = AttendanceCalculator.formatDateKey(_selectedDate);
    final map = <String, AttendanceRecord>{};
    for (final record in _yearRecords) {
      if (record.date == key) {
        map[record.teacherId] = record;
      }
    }
    return map;
  }

  Holiday? get holidayForSelectedDate {
    final key = AttendanceCalculator.formatDateKey(_selectedDate);
    for (final h in _yearHolidays) {
      if (h.date == key) return h;
    }
    return null;
  }

  DailyAttendanceOverview get dailyOverview {
    return AttendanceCalculator.computeDailyOverview(
      teachers: activeTeachers,
      recordsByTeacherId: recordsForSelectedDate,
    );
  }

  List<TeacherYearlySummary> get yearlySummaries {
    final year = activeYear;
    if (year == null) return const [];
    return activeTeachers
        .map(
          (teacher) => AttendanceCalculator.computeTeacherYearlySummary(
            teacher: teacher,
            year: year,
            records: _yearRecords,
            holidays: _yearHolidays,
          ),
        )
        .toList();
  }

  double get schoolYearlyAveragePercentage {
    final summaries = yearlySummaries.where((s) => s.markedDays > 0).toList();
    if (summaries.isEmpty) return 0.0;
    final total = summaries.fold<double>(
      0.0,
      (sum, item) => sum + item.attendancePercentage,
    );
    return total / summaries.length;
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedDepartment(String department) {
    _selectedDepartment = department;
    notifyListeners();
  }

  void setShowArchivedTeachers(bool show) {
    _showArchivedTeachers = show;
    notifyListeners();
  }

  void setSelectedDate(DateTime date) {
    _selectedDate = DateTime(date.year, date.month, date.day);
    _selectedMonth = DateTime(date.year, date.month, 1);
    notifyListeners();
  }

  void shiftSelectedDate(int days) {
    setSelectedDate(_selectedDate.add(Duration(days: days)));
  }

  void setSelectedMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month, 1);
    notifyListeners();
  }

  void selectAcademicYear(AcademicYear year) {
    if (_selectedYearId == year.id) return;
    _selectedYearId = year.id;
    _clampDatesToYear(year);
    final user = _currentUser;
    if (user != null) {
      _subscribeYearStreams(user.uid, year.id);
    }
    notifyListeners();
  }

  void _clampDatesToYear(AcademicYear year) {
    if (!year.containsDate(_selectedDate)) {
      final now = DateTime.now();
      if (year.containsDate(now)) {
        _selectedDate = DateTime(now.year, now.month, now.day);
      } else {
        _selectedDate = year.startDateTime;
      }
      _selectedMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
    }
  }

  void _onAuthChanged(AuthSessionUser? user) {
    final previousUid = _currentUser?.uid;
    _currentUser = user;
    if (user == null) {
      _cancelAllDataSubscriptions();
      _academicYears = [];
      _teachers = [];
      _yearRecords = [];
      _yearHolidays = [];
      _selectedYearId = null;
      notifyListeners();
      return;
    }

    if (previousUid != user.uid) {
      _subscribeOwnerStreams(user.uid);
    }
    notifyListeners();
  }

  void _subscribeOwnerStreams(String ownerId) {
    _yearsSub?.cancel();
    _teachersSub?.cancel();

    _yearsSub = _repository.watchAcademicYears(ownerId).listen(
      (years) {
        _academicYears = years;
        final currentActive = activeYear;
        if (currentActive != null) {
          final changedYear = _selectedYearId != currentActive.id;
          _selectedYearId = currentActive.id;
          if (changedYear || _recordsSub == null) {
            _clampDatesToYear(currentActive);
            _subscribeYearStreams(ownerId, currentActive.id);
          }
        } else {
          _recordsSub?.cancel();
          _holidaysSub?.cancel();
          _recordsSub = null;
          _holidaysSub = null;
          _yearRecords = [];
          _yearHolidays = [];
        }
        notifyListeners();
      },
      onError: (Object err) {
        _errorMessage = err.toString();
        notifyListeners();
      },
    );

    _teachersSub = _repository.watchTeachers(ownerId).listen(
      (teachers) {
        _teachers = teachers;
        notifyListeners();
      },
      onError: (Object err) {
        _errorMessage = err.toString();
        notifyListeners();
      },
    );
  }

  void _subscribeYearStreams(String ownerId, String yearId) {
    _recordsSub?.cancel();
    _holidaysSub?.cancel();

    _recordsSub = _repository.watchAttendanceForYear(ownerId, yearId).listen(
      (records) {
        _yearRecords = records;
        notifyListeners();
      },
      onError: (Object err) {
        _errorMessage = err.toString();
        notifyListeners();
      },
    );

    _holidaysSub = _repository.watchHolidaysForYear(ownerId, yearId).listen(
      (holidays) {
        _yearHolidays = holidays;
        notifyListeners();
      },
      onError: (Object err) {
        _errorMessage = err.toString();
        notifyListeners();
      },
    );
  }

  void _cancelAllDataSubscriptions() {
    _yearsSub?.cancel();
    _teachersSub?.cancel();
    _recordsSub?.cancel();
    _holidaysSub?.cancel();
    _yearsSub = null;
    _teachersSub = null;
    _recordsSub = null;
    _holidaysSub = null;
  }

  Future<bool> signInWithGoogle() async {
    _isAuthBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final user = await _repository.signInWithGoogle();
      if (user != null) {
        _currentUser = user;
        _subscribeOwnerStreams(user.uid);
      }
      return user != null;
    } catch (err) {
      _errorMessage = 'Sign-in failed: $err';
      return false;
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<AuthSessionUser?> ensureSignedIn() async {
    if (_currentUser != null) return _currentUser;
    final ok = await signInWithGoogle();
    return ok ? _currentUser : null;
  }

  Future<void> signOut() async {
    _errorMessage = null;
    await _repository.signOut();
  }

  Future<void> saveAcademicYear({
    String? existingId,
    required String schoolName,
    required String label,
    required String startDate,
    required String endDate,
    required List<int> workingDays,
    required int casualLeaveQuota,
    required int medicalLeaveQuota,
    required int earnedLeaveQuota,
    bool setAsActive = true,
  }) async {
    final user = await ensureSignedIn();
    if (user == null) return;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final nowIso = DateTime.now().toIso8601String();
      final existing = existingId == null
          ? null
          : _academicYears.where((y) => y.id == existingId).firstOrNull;
      final id = existingId ??
          '${user.uid}_ay_${DateTime.now().millisecondsSinceEpoch}';
      final model = AcademicYear(
        id: id,
        ownerId: user.uid,
        schoolName: schoolName.trim(),
        label: label.trim(),
        startDate: startDate,
        endDate: endDate,
        workingDays: workingDays.toList()..sort(),
        casualLeaveQuota: casualLeaveQuota,
        medicalLeaveQuota: medicalLeaveQuota,
        earnedLeaveQuota: earnedLeaveQuota,
        isActive: setAsActive || (existing?.isActive ?? false),
        createdAt: existing?.createdAt ?? nowIso,
        updatedAt: nowIso,
      );
      await _repository.saveAcademicYear(model, setAsActive: setAsActive);
      if (setAsActive) {
        _selectedYearId = model.id;
        _subscribeYearStreams(user.uid, model.id);
      }
    } catch (err) {
      _errorMessage = err.toString();
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> makeAcademicYearActive(AcademicYear year) async {
    final user = await ensureSignedIn();
    if (user == null) return;
    _selectedYearId = year.id;
    _subscribeYearStreams(user.uid, year.id);
    await _repository.setActiveAcademicYear(user.uid, year.id);
    _clampDatesToYear(year);
    notifyListeners();
  }

  Future<void> deleteAcademicYear(AcademicYear year) async {
    final user = await ensureSignedIn();
    if (user == null) return;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final wasSelected = _selectedYearId == year.id || activeYear?.id == year.id;
      final remaining =
          _academicYears.where((y) => y.id != year.id).toList();
      await _repository.deleteAcademicYear(user.uid, year.id);

      if (wasSelected) {
        if (remaining.isNotEmpty) {
          final nextYear = remaining.first;
          _selectedYearId = nextYear.id;
          _subscribeYearStreams(user.uid, nextYear.id);
          await _repository.setActiveAcademicYear(user.uid, nextYear.id);
          _clampDatesToYear(nextYear);
        } else {
          _recordsSub?.cancel();
          _holidaysSub?.cancel();
          _recordsSub = null;
          _holidaysSub = null;
          _yearRecords = [];
          _yearHolidays = [];
          _selectedYearId = null;
        }
      }
    } catch (err) {
      _errorMessage = err.toString();
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> saveTeacher({
    String? existingId,
    required String employeeCode,
    required String fullName,
    required String department,
    required String designation,
    required String email,
    required String phone,
    required String joiningDate,
    bool isActive = true,
  }) async {
    final user = await ensureSignedIn();
    if (user == null) return;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final nowIso = DateTime.now().toIso8601String();
      final existing = existingId == null
          ? null
          : _teachers.where((t) => t.id == existingId).firstOrNull;
      final id =
          existingId ?? '${user.uid}_tch_${DateTime.now().millisecondsSinceEpoch}';
      final teacher = Teacher(
        id: id,
        ownerId: user.uid,
        employeeCode: employeeCode.trim(),
        fullName: fullName.trim(),
        department: department.trim().isEmpty ? 'General' : department.trim(),
        designation:
            designation.trim().isEmpty ? 'Teacher' : designation.trim(),
        email: email.trim(),
        phone: phone.trim(),
        joiningDate: joiningDate,
        isActive: isActive,
        createdAt: existing?.createdAt ?? nowIso,
        updatedAt: nowIso,
      );
      await _repository.saveTeacher(teacher);
    } catch (err) {
      _errorMessage = err.toString();
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> toggleTeacherActive(Teacher teacher) async {
    final user = await ensureSignedIn();
    if (user == null) return;
    await _repository.saveTeacher(
      teacher.copyWith(
        isActive: !teacher.isActive,
        updatedAt: DateTime.now().toIso8601String(),
      ),
    );
  }

  Future<void> deleteTeacher(Teacher teacher) async {
    final user = await ensureSignedIn();
    if (user == null) return;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.deleteTeacher(user.uid, teacher.id);
    } catch (err) {
      _errorMessage = err.toString();
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> markAttendance({
    required Teacher teacher,
    required DateTime date,
    required AttendanceStatus status,
    String? checkInTime,
    String? checkOutTime,
    String? remarks,
  }) async {
    final user = await ensureSignedIn();
    final year = activeYear;
    if (user == null || year == null) return;

    final dateKey = AttendanceCalculator.formatDateKey(date);
    final monthKey = AttendanceCalculator.formatMonthKey(date);
    final id = AttendanceRecord.buildId(
      ownerId: user.uid,
      academicYearId: year.id,
      teacherId: teacher.id,
      date: dateKey,
    );

    final existing = _yearRecords.where((r) => r.id == id).firstOrNull;
    final defaultIn = status.countsAsPresence ? '08:30' : '';
    final defaultOut = status.countsAsPresence ? '15:30' : '';

    final record = AttendanceRecord(
      id: id,
      ownerId: user.uid,
      academicYearId: year.id,
      teacherId: teacher.id,
      date: dateKey,
      monthKey: monthKey,
      status: status,
      checkInTime: checkInTime ?? existing?.checkInTime ?? defaultIn,
      checkOutTime: checkOutTime ?? existing?.checkOutTime ?? defaultOut,
      remarks: remarks ?? existing?.remarks ?? '',
      markedBy: user.displayName,
      updatedAt: DateTime.now().toIso8601String(),
    );

    try {
      await _repository.saveAttendanceRecord(record);
    } catch (err) {
      _errorMessage = err.toString();
      notifyListeners();
    }
  }

  Future<int> markAllUnmarkedPresent(DateTime date) async {
    final user = await ensureSignedIn();
    final year = activeYear;
    if (user == null || year == null) return 0;

    final dateKey = AttendanceCalculator.formatDateKey(date);
    final monthKey = AttendanceCalculator.formatMonthKey(date);
    final existingTeacherIds = _yearRecords
        .where((r) => r.date == dateKey)
        .map((r) => r.teacherId)
        .toSet();

    final nowIso = DateTime.now().toIso8601String();
    final batch = <AttendanceRecord>[];
    for (final teacher in activeTeachers) {
      if (existingTeacherIds.contains(teacher.id)) continue;
      batch.add(
        AttendanceRecord(
          id: AttendanceRecord.buildId(
            ownerId: user.uid,
            academicYearId: year.id,
            teacherId: teacher.id,
            date: dateKey,
          ),
          ownerId: user.uid,
          academicYearId: year.id,
          teacherId: teacher.id,
          date: dateKey,
          monthKey: monthKey,
          status: AttendanceStatus.present,
          checkInTime: '08:30',
          checkOutTime: '15:30',
          remarks: '',
          markedBy: user.displayName,
          updatedAt: nowIso,
        ),
      );
    }

    if (batch.isEmpty) return 0;
    _isSaving = true;
    notifyListeners();
    try {
      await _repository.batchSaveAttendanceRecords(batch);
      return batch.length;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> clearAttendance(Teacher teacher, DateTime date) async {
    final user = await ensureSignedIn();
    final year = activeYear;
    if (user == null || year == null) return;
    final id = AttendanceRecord.buildId(
      ownerId: user.uid,
      academicYearId: year.id,
      teacherId: teacher.id,
      date: AttendanceCalculator.formatDateKey(date),
    );
    await _repository.deleteAttendanceRecord(id);
  }

  Future<void> saveHoliday({
    required DateTime date,
    required String name,
    required HolidayType type,
  }) async {
    final user = await ensureSignedIn();
    final year = activeYear;
    if (user == null || year == null) return;

    final dateKey = AttendanceCalculator.formatDateKey(date);
    final holidayId = Holiday.buildId(
      ownerId: user.uid,
      academicYearId: year.id,
      date: dateKey,
    );
    final existing =
        _yearHolidays.where((h) => h.id == holidayId).firstOrNull;
    final holiday = Holiday(
      id: holidayId,
      ownerId: user.uid,
      academicYearId: year.id,
      date: dateKey,
      name: name.trim(),
      type: type,
      createdAt: existing?.createdAt ?? DateTime.now().toIso8601String(),
    );
    await _repository.saveHoliday(holiday);
  }

  Future<void> deleteHoliday(Holiday holiday) async {
    final user = await ensureSignedIn();
    if (user == null) return;
    await _repository.deleteHoliday(holiday.id);
  }

  Future<void> seedSampleSchool() async {
    final user = await ensureSignedIn();
    if (user == null) return;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.seedSampleData(user.uid, user.displayName);
    } catch (err) {
      _errorMessage = err.toString();
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _cancelAllDataSubscriptions();
    super.dispose();
  }
}
