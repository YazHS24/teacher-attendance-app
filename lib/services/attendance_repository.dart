import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../firebase_options.dart';
import '../models/attendance_models.dart';
import '../utils/attendance_calculator.dart';
import 'firestore_error_info.dart';

class AuthSessionUser {
  const AuthSessionUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
  });

  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;

  factory AuthSessionUser.fromFirebaseUser(User user) {
    return AuthSessionUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : (user.email ?? 'Administrator'),
      photoUrl: user.photoURL,
    );
  }
}

abstract class AttendanceRepository {
  Stream<AuthSessionUser?> authStateChanges();
  AuthSessionUser? get currentUser;
  Future<AuthSessionUser?> signInWithGoogle();
  Future<void> signOut();

  Stream<List<AcademicYear>> watchAcademicYears(String ownerId);
  Stream<List<Teacher>> watchTeachers(String ownerId);
  Stream<List<AttendanceRecord>> watchAttendanceForYear(
    String ownerId,
    String academicYearId,
  );
  Stream<List<Holiday>> watchHolidaysForYear(
    String ownerId,
    String academicYearId,
  );

  Future<void> saveAcademicYear(AcademicYear year, {bool setAsActive = false});
  Future<void> setActiveAcademicYear(String ownerId, String yearId);
  Future<void> deleteAcademicYear(String ownerId, String yearId);
  Future<void> saveTeacher(Teacher teacher);
  Future<void> deleteTeacher(String ownerId, String teacherId);
  Future<void> saveAttendanceRecord(AttendanceRecord record);
  Future<void> batchSaveAttendanceRecords(List<AttendanceRecord> records);
  Future<void> deleteAttendanceRecord(String recordId);
  Future<void> saveHoliday(Holiday holiday);
  Future<void> deleteHoliday(String holidayId);
  Future<void> seedSampleData(String ownerId, String markedBy);
}

class FirebaseAttendanceRepository implements AttendanceRepository {
  FirebaseAttendanceRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ??
            FirebaseFirestore.instanceFor(
              app: Firebase.app(),
              databaseId: DefaultFirebaseOptions.firestoreDatabaseId,
            );

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  @override
  AuthSessionUser? get currentUser {
    final user = _auth.currentUser;
    return user == null ? null : AuthSessionUser.fromFirebaseUser(user);
  }

  @override
  Stream<AuthSessionUser?> authStateChanges() {
    return _auth.authStateChanges().map(
          (user) => user == null ? null : AuthSessionUser.fromFirebaseUser(user),
        );
  }

  @override
  Future<AuthSessionUser?> signInWithGoogle() async {
    final provider = GoogleAuthProvider();
    provider.setCustomParameters({'prompt': 'select_account'});
    final UserCredential credential;
    if (kIsWeb) {
      credential = await _auth.signInWithPopup(provider);
    } else {
      credential = await _auth.signInWithProvider(provider);
    }
    final user = credential.user;
    return user == null ? null : AuthSessionUser.fromFirebaseUser(user);
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Stream<List<AcademicYear>> watchAcademicYears(String ownerId) {
    return _db
        .collection('academicYears')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snap) {
      final items = snap.docs
          .map((doc) => AcademicYear.fromMap(doc.id, doc.data()))
          .toList();
      items.sort((a, b) => b.startDate.compareTo(a.startDate));
      return items;
    }).handleError((Object err) {
      throwStructuredFirestoreError(
        err,
        OperationType.list,
        'academicYears',
        _auth,
      );
    });
  }

  @override
  Stream<List<Teacher>> watchTeachers(String ownerId) {
    return _db
        .collection('teachers')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snap) {
      final items =
          snap.docs.map((doc) => Teacher.fromMap(doc.id, doc.data())).toList();
      items.sort((a, b) => a.fullName.toLowerCase().compareTo(
            b.fullName.toLowerCase(),
          ));
      return items;
    }).handleError((Object err) {
      throwStructuredFirestoreError(
        err,
        OperationType.list,
        'teachers',
        _auth,
      );
    });
  }

  @override
  Stream<List<AttendanceRecord>> watchAttendanceForYear(
    String ownerId,
    String academicYearId,
  ) {
    return _db
        .collection('attendanceRecords')
        .where('ownerId', isEqualTo: ownerId)
        .where('academicYearId', isEqualTo: academicYearId)
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((doc) => AttendanceRecord.fromMap(doc.id, doc.data()))
          .toList();
    }).handleError((Object err) {
      throwStructuredFirestoreError(
        err,
        OperationType.list,
        'attendanceRecords',
        _auth,
      );
    });
  }

  @override
  Stream<List<Holiday>> watchHolidaysForYear(
    String ownerId,
    String academicYearId,
  ) {
    return _db
        .collection('holidays')
        .where('ownerId', isEqualTo: ownerId)
        .where('academicYearId', isEqualTo: academicYearId)
        .snapshots()
        .map((snap) {
      final items =
          snap.docs.map((doc) => Holiday.fromMap(doc.id, doc.data())).toList();
      items.sort((a, b) => a.date.compareTo(b.date));
      return items;
    }).handleError((Object err) {
      throwStructuredFirestoreError(
        err,
        OperationType.list,
        'holidays',
        _auth,
      );
    });
  }

  @override
  Future<void> saveAcademicYear(
    AcademicYear year, {
    bool setAsActive = false,
  }) async {
    try {
      final batch = _db.batch();
      if (setAsActive || year.isActive) {
        final existing = await _db
            .collection('academicYears')
            .where('ownerId', isEqualTo: year.ownerId)
            .get();
        for (final doc in existing.docs) {
          if (doc.id != year.id) {
            batch.update(doc.reference, {'isActive': false});
          }
        }
      }
      final ref = _db.collection('academicYears').doc(year.id);
      batch.set(
        ref,
        year.copyWith(isActive: setAsActive ? true : year.isActive).toMap(),
        SetOptions(merge: true),
      );
      await batch.commit();
    } catch (err) {
      throwStructuredFirestoreError(
        err,
        OperationType.write,
        'academicYears/${year.id}',
        _auth,
      );
    }
  }

  @override
  Future<void> setActiveAcademicYear(String ownerId, String yearId) async {
    try {
      final existing = await _db
          .collection('academicYears')
          .where('ownerId', isEqualTo: ownerId)
          .get();
      final batch = _db.batch();
      final now = DateTime.now().toIso8601String();
      for (final doc in existing.docs) {
        batch.update(doc.reference, {
          'isActive': doc.id == yearId,
          'updatedAt': now,
        });
      }
      await batch.commit();
    } catch (err) {
      throwStructuredFirestoreError(
        err,
        OperationType.update,
        'academicYears/$yearId',
        _auth,
      );
    }
  }

  Future<void> _batchDeleteRefs(
    List<DocumentReference<Map<String, dynamic>>> refs,
  ) async {
    const chunkSize = 400;
    for (var i = 0; i < refs.length; i += chunkSize) {
      final chunk = refs.sublist(
        i,
        (i + chunkSize) > refs.length ? refs.length : i + chunkSize,
      );
      final batch = _db.batch();
      for (final ref in chunk) {
        batch.delete(ref);
      }
      await batch.commit();
    }
  }

  @override
  Future<void> deleteAcademicYear(String ownerId, String yearId) async {
    try {
      final recordsSnap = await _db
          .collection('attendanceRecords')
          .where('ownerId', isEqualTo: ownerId)
          .where('academicYearId', isEqualTo: yearId)
          .get();
      final holidaysSnap = await _db
          .collection('holidays')
          .where('ownerId', isEqualTo: ownerId)
          .where('academicYearId', isEqualTo: yearId)
          .get();
      final refs = <DocumentReference<Map<String, dynamic>>>[
        ...recordsSnap.docs.map((d) => d.reference),
        ...holidaysSnap.docs.map((d) => d.reference),
        _db.collection('academicYears').doc(yearId),
      ];
      await _batchDeleteRefs(refs);
    } catch (err) {
      throwStructuredFirestoreError(
        err,
        OperationType.delete,
        'academicYears/$yearId',
        _auth,
      );
    }
  }

  @override
  Future<void> saveTeacher(Teacher teacher) async {
    try {
      await _db
          .collection('teachers')
          .doc(teacher.id)
          .set(teacher.toMap(), SetOptions(merge: true));
    } catch (err) {
      throwStructuredFirestoreError(
        err,
        OperationType.write,
        'teachers/${teacher.id}',
        _auth,
      );
    }
  }

  @override
  Future<void> deleteTeacher(String ownerId, String teacherId) async {
    try {
      final recordsSnap = await _db
          .collection('attendanceRecords')
          .where('ownerId', isEqualTo: ownerId)
          .where('teacherId', isEqualTo: teacherId)
          .get();
      final refs = <DocumentReference<Map<String, dynamic>>>[
        ...recordsSnap.docs.map((d) => d.reference),
        _db.collection('teachers').doc(teacherId),
      ];
      await _batchDeleteRefs(refs);
    } catch (err) {
      throwStructuredFirestoreError(
        err,
        OperationType.delete,
        'teachers/$teacherId',
        _auth,
      );
    }
  }

  @override
  Future<void> saveAttendanceRecord(AttendanceRecord record) async {
    try {
      await _db
          .collection('attendanceRecords')
          .doc(record.id)
          .set(record.toMap(), SetOptions(merge: true));
    } catch (err) {
      throwStructuredFirestoreError(
        err,
        OperationType.write,
        'attendanceRecords/${record.id}',
        _auth,
      );
    }
  }

  @override
  Future<void> batchSaveAttendanceRecords(
    List<AttendanceRecord> records,
  ) async {
    if (records.isEmpty) return;
    try {
      // Keep each WriteBatch <= 4 records so parent existence/ownership rule
      // lookups (exists + get on academicYears and teachers) stay <= 16
      // lookups per batch, safely below Firestore's 20-lookup batch limit.
      const chunkSize = 4;
      for (var i = 0; i < records.length; i += chunkSize) {
        final chunk = records.sublist(
          i,
          (i + chunkSize) > records.length ? records.length : i + chunkSize,
        );
        final batch = _db.batch();
        for (final record in chunk) {
          final ref = _db.collection('attendanceRecords').doc(record.id);
          batch.set(ref, record.toMap(), SetOptions(merge: true));
        }
        await batch.commit();
      }
    } catch (err) {
      throwStructuredFirestoreError(
        err,
        OperationType.write,
        'attendanceRecords',
        _auth,
      );
    }
  }

  @override
  Future<void> deleteAttendanceRecord(String recordId) async {
    try {
      await _db.collection('attendanceRecords').doc(recordId).delete();
    } catch (err) {
      throwStructuredFirestoreError(
        err,
        OperationType.delete,
        'attendanceRecords/$recordId',
        _auth,
      );
    }
  }

  @override
  Future<void> saveHoliday(Holiday holiday) async {
    try {
      await _db
          .collection('holidays')
          .doc(holiday.id)
          .set(holiday.toMap(), SetOptions(merge: true));
    } catch (err) {
      throwStructuredFirestoreError(
        err,
        OperationType.write,
        'holidays/${holiday.id}',
        _auth,
      );
    }
  }

  @override
  Future<void> deleteHoliday(String holidayId) async {
    try {
      await _db.collection('holidays').doc(holidayId).delete();
    } catch (err) {
      throwStructuredFirestoreError(
        err,
        OperationType.delete,
        'holidays/$holidayId',
        _auth,
      );
    }
  }

  @override
  Future<void> seedSampleData(String ownerId, String markedBy) async {
    final seed = SampleSchoolGenerator.build(ownerId: ownerId, markedBy: markedBy);

    // Preserve createdAt if any deterministic sample documents already exist.
    final existingYears = await _db
        .collection('academicYears')
        .where('ownerId', isEqualTo: ownerId)
        .get();
    final existingYearCreatedAt = <String, String>{
      for (final d in existingYears.docs)
        if (d.data()['createdAt'] is String) d.id: d.data()['createdAt'] as String,
    };

    final yearToSave = existingYearCreatedAt.containsKey(seed.academicYear.id)
        ? seed.academicYear.copyWith(
            createdAt: existingYearCreatedAt[seed.academicYear.id],
          )
        : seed.academicYear;
    await saveAcademicYear(yearToSave, setAsActive: true);

    final existingTeachers = await _db
        .collection('teachers')
        .where('ownerId', isEqualTo: ownerId)
        .get();
    final existingTeacherCreatedAt = <String, String>{
      for (final d in existingTeachers.docs)
        if (d.data()['createdAt'] is String) d.id: d.data()['createdAt'] as String,
    };

    final existingHolidays = await _db
        .collection('holidays')
        .where('ownerId', isEqualTo: ownerId)
        .where('academicYearId', isEqualTo: seed.academicYear.id)
        .get();
    final existingHolidayCreatedAt = <String, String>{
      for (final d in existingHolidays.docs)
        if (d.data()['createdAt'] is String) d.id: d.data()['createdAt'] as String,
    };

    try {
      final batch = _db.batch();
      for (final teacher in seed.teachers) {
        final preserved = existingTeacherCreatedAt[teacher.id];
        final t = preserved != null ? teacher.copyWith(createdAt: preserved) : teacher;
        batch.set(
          _db.collection('teachers').doc(t.id),
          t.toMap(),
          SetOptions(merge: true),
        );
      }
      for (final holiday in seed.holidays) {
        final preserved = existingHolidayCreatedAt[holiday.id];
        final h = preserved != null
            ? Holiday(
                id: holiday.id,
                ownerId: holiday.ownerId,
                academicYearId: holiday.academicYearId,
                date: holiday.date,
                name: holiday.name,
                type: holiday.type,
                createdAt: preserved,
              )
            : holiday;
        batch.set(
          _db.collection('holidays').doc(h.id),
          h.toMap(),
          SetOptions(merge: true),
        );
      }
      await batch.commit();
    } catch (err) {
      throwStructuredFirestoreError(
        err,
        OperationType.write,
        'teachers',
        _auth,
      );
    }
    await batchSaveAttendanceRecords(seed.records);
  }
}

class InMemoryAttendanceRepository implements AttendanceRepository {
  InMemoryAttendanceRepository({AuthSessionUser? initialUser})
      : _currentUser = initialUser {
    _authController.add(_currentUser);
  }

  AuthSessionUser? _currentUser;
  final _authController = StreamController<AuthSessionUser?>.broadcast();
  final _yearsController = StreamController<List<AcademicYear>>.broadcast();
  final _teachersController = StreamController<List<Teacher>>.broadcast();
  final _recordsController =
      StreamController<List<AttendanceRecord>>.broadcast();
  final _holidaysController = StreamController<List<Holiday>>.broadcast();

  final Map<String, AcademicYear> _years = {};
  final Map<String, Teacher> _teachers = {};
  final Map<String, AttendanceRecord> _records = {};
  final Map<String, Holiday> _holidays = {};

  @override
  AuthSessionUser? get currentUser => _currentUser;

  @override
  Stream<AuthSessionUser?> authStateChanges() async* {
    yield _currentUser;
    yield* _authController.stream;
  }

  @override
  Future<AuthSessionUser?> signInWithGoogle() async {
    _currentUser ??= const AuthSessionUser(
      uid: 'test-admin-uid',
      email: 'principal@school.edu',
      displayName: 'Principal Admin',
    );
    _authController.add(_currentUser);
    return _currentUser;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _authController.add(null);
  }

  void _emitYears(String ownerId) {
    final items = _years.values.where((e) => e.ownerId == ownerId).toList()
      ..sort((a, b) => b.startDate.compareTo(a.startDate));
    _yearsController.add(items);
  }

  void _emitTeachers(String ownerId) {
    final items = _teachers.values.where((e) => e.ownerId == ownerId).toList()
      ..sort((a, b) =>
          a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()));
    _teachersController.add(items);
  }

  void _emitRecords(String ownerId, String yearId) {
    final items = _records.values
        .where((e) => e.ownerId == ownerId && e.academicYearId == yearId)
        .toList();
    _recordsController.add(items);
  }

  void _emitHolidays(String ownerId, String yearId) {
    final items = _holidays.values
        .where((e) => e.ownerId == ownerId && e.academicYearId == yearId)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    _holidaysController.add(items);
  }

  @override
  Stream<List<AcademicYear>> watchAcademicYears(String ownerId) async* {
    yield _years.values.where((e) => e.ownerId == ownerId).toList()
      ..sort((a, b) => b.startDate.compareTo(a.startDate));
    yield* _yearsController.stream;
  }

  @override
  Stream<List<Teacher>> watchTeachers(String ownerId) async* {
    yield _teachers.values.where((e) => e.ownerId == ownerId).toList()
      ..sort((a, b) =>
          a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()));
    yield* _teachersController.stream;
  }

  @override
  Stream<List<AttendanceRecord>> watchAttendanceForYear(
    String ownerId,
    String academicYearId,
  ) async* {
    yield _records.values
        .where((e) =>
            e.ownerId == ownerId && e.academicYearId == academicYearId)
        .toList();
    yield* _recordsController.stream.map(
      (list) => list
          .where((e) =>
              e.ownerId == ownerId && e.academicYearId == academicYearId)
          .toList(),
    );
  }

  @override
  Stream<List<Holiday>> watchHolidaysForYear(
    String ownerId,
    String academicYearId,
  ) async* {
    yield _holidays.values
        .where((e) =>
            e.ownerId == ownerId && e.academicYearId == academicYearId)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    yield* _holidaysController.stream.map(
      (list) => list
          .where((e) =>
              e.ownerId == ownerId && e.academicYearId == academicYearId)
          .toList(),
    );
  }

  @override
  Future<void> saveAcademicYear(
    AcademicYear year, {
    bool setAsActive = false,
  }) async {
    if (setAsActive || year.isActive) {
      for (final entry in _years.entries.toList()) {
        if (entry.value.ownerId == year.ownerId && entry.key != year.id) {
          _years[entry.key] = entry.value.copyWith(isActive: false);
        }
      }
    }
    _years[year.id] = year.copyWith(isActive: setAsActive ? true : year.isActive);
    _emitYears(year.ownerId);
  }

  @override
  Future<void> setActiveAcademicYear(String ownerId, String yearId) async {
    for (final entry in _years.entries.toList()) {
      if (entry.value.ownerId == ownerId) {
        _years[entry.key] =
            entry.value.copyWith(isActive: entry.key == yearId);
      }
    }
    _emitYears(ownerId);
  }

  @override
  Future<void> deleteAcademicYear(String ownerId, String yearId) async {
    _years.removeWhere((id, y) => id == yearId && y.ownerId == ownerId);
    _records.removeWhere(
      (_, r) => r.ownerId == ownerId && r.academicYearId == yearId,
    );
    _holidays.removeWhere(
      (_, h) => h.ownerId == ownerId && h.academicYearId == yearId,
    );
    _emitYears(ownerId);
    _emitRecords(ownerId, yearId);
    _emitHolidays(ownerId, yearId);
  }

  @override
  Future<void> saveTeacher(Teacher teacher) async {
    _teachers[teacher.id] = teacher;
    _emitTeachers(teacher.ownerId);
  }

  @override
  Future<void> deleteTeacher(String ownerId, String teacherId) async {
    final affectedYears = _records.values
        .where((r) => r.ownerId == ownerId && r.teacherId == teacherId)
        .map((r) => r.academicYearId)
        .toSet();
    _teachers.removeWhere((id, t) => id == teacherId && t.ownerId == ownerId);
    _records.removeWhere(
      (_, r) => r.ownerId == ownerId && r.teacherId == teacherId,
    );
    _emitTeachers(ownerId);
    for (final yearId in affectedYears) {
      _emitRecords(ownerId, yearId);
    }
  }

  @override
  Future<void> saveAttendanceRecord(AttendanceRecord record) async {
    _records[record.id] = record;
    _emitRecords(record.ownerId, record.academicYearId);
  }

  @override
  Future<void> batchSaveAttendanceRecords(
    List<AttendanceRecord> records,
  ) async {
    if (records.isEmpty) return;
    for (final record in records) {
      _records[record.id] = record;
    }
    _emitRecords(records.first.ownerId, records.first.academicYearId);
  }

  @override
  Future<void> deleteAttendanceRecord(String recordId) async {
    final removed = _records.remove(recordId);
    if (removed != null) {
      _emitRecords(removed.ownerId, removed.academicYearId);
    }
  }

  @override
  Future<void> saveHoliday(Holiday holiday) async {
    _holidays[holiday.id] = holiday;
    _emitHolidays(holiday.ownerId, holiday.academicYearId);
  }

  @override
  Future<void> deleteHoliday(String holidayId) async {
    final removed = _holidays.remove(holidayId);
    if (removed != null) {
      _emitHolidays(removed.ownerId, removed.academicYearId);
    }
  }

  @override
  Future<void> seedSampleData(String ownerId, String markedBy) async {
    final seed = SampleSchoolGenerator.build(ownerId: ownerId, markedBy: markedBy);
    await saveAcademicYear(seed.academicYear, setAsActive: true);
    for (final t in seed.teachers) {
      _teachers[t.id] = t;
    }
    for (final h in seed.holidays) {
      _holidays[h.id] = h;
    }
    for (final r in seed.records) {
      _records[r.id] = r;
    }
    _emitTeachers(ownerId);
    _emitHolidays(ownerId, seed.academicYear.id);
    _emitRecords(ownerId, seed.academicYear.id);
  }
}

class SampleSchoolSeed {
  const SampleSchoolSeed({
    required this.academicYear,
    required this.teachers,
    required this.holidays,
    required this.records,
  });

  final AcademicYear academicYear;
  final List<Teacher> teachers;
  final List<Holiday> holidays;
  final List<AttendanceRecord> records;
}

class SampleSchoolGenerator {
  static SampleSchoolSeed build({
    required String ownerId,
    required String markedBy,
  }) {
    final now = DateTime.now();
    // Standard academic year spanning April of current/prior year to March next year
    final startYear = now.month >= 4 ? now.year : now.year - 1;
    final endYear = startYear + 1;
    final yearId = '${ownerId}_ay_${startYear}_$endYear';
    final nowIso = now.toIso8601String();

    final academicYear = AcademicYear(
      id: yearId,
      ownerId: ownerId,
      schoolName: 'Oakridge Senior Secondary School',
      label: '$startYear-${(endYear % 100).toString().padLeft(2, '0')}',
      startDate: '$startYear-04-01',
      endDate: '$endYear-03-31',
      workingDays: const [1, 2, 3, 4, 5, 6],
      casualLeaveQuota: 12,
      medicalLeaveQuota: 10,
      earnedLeaveQuota: 15,
      isActive: true,
      createdAt: nowIso,
      updatedAt: nowIso,
    );

    final teacherSpecs = [
      ('TCH-101', 'Ananya Sharma', 'Mathematics', 'Senior PGT'),
      ('TCH-102', 'Rajesh Iyer', 'Physics & Lab', 'HOD Science'),
      ('TCH-103', 'Meera Nair', 'English Literature', 'TGT'),
      ('TCH-104', 'Vikram Deshmukh', 'Computer Science', 'Lead Instructor'),
      ('TCH-105', 'Priya Kulkarni', 'Chemistry', 'PGT'),
      ('TCH-106', 'Arjun Mehta', 'Social Studies', 'TGT'),
      ('TCH-107', 'Kavita Verma', 'Biology', 'PGT'),
      ('TCH-108', 'Siddharth Rao', 'Physical Education', 'Sports Coach'),
    ];

    final teachers = <Teacher>[];
    for (var i = 0; i < teacherSpecs.length; i++) {
      final spec = teacherSpecs[i];
      teachers.add(
        Teacher(
          id: '${ownerId}_tch_${i + 1}',
          ownerId: ownerId,
          employeeCode: spec.$1,
          fullName: spec.$2,
          department: spec.$3,
          designation: spec.$4,
          email: '${spec.$2.toLowerCase().replaceAll(' ', '.')}@oakridge.edu',
          phone: '+91 98${10000000 + i * 113456}',
          joiningDate: '$startYear-04-01',
          isActive: true,
          createdAt: nowIso,
          updatedAt: nowIso,
        ),
      );
    }

    final holidaySpecs = [
      ('$startYear-05-01', 'Labour Day', HolidayType.public),
      ('$startYear-08-15', 'Independence Day', HolidayType.public),
      ('$startYear-09-05', 'Teachers Day Celebration Break', HolidayType.school),
      ('$startYear-10-02', 'Gandhi Jayanti', HolidayType.public),
      ('$startYear-11-08', 'Autumn Term Break', HolidayType.vacation),
      ('$startYear-12-25', 'Winter Break', HolidayType.vacation),
      ('$endYear-01-26', 'Republic Day', HolidayType.public),
    ];

    final holidays = holidaySpecs
        .map(
          (h) => Holiday(
            id: Holiday.buildId(
              ownerId: ownerId,
              academicYearId: yearId,
              date: h.$1,
            ),
            ownerId: ownerId,
            academicYearId: yearId,
            date: h.$1,
            name: h.$2,
            type: h.$3,
            createdAt: nowIso,
          ),
        )
        .toList();

    final holidayDateSet = holidays.map((h) => h.date).toSet();
    final workingDates = AttendanceCalculator.computeWorkingDates(
      academicYear,
      holidayDateSet,
      upToDate: now.subtract(const Duration(days: 1)),
    );

    // Seed up to the last 24 working days so yearly and monthly grids feel rich immediately
    final recentDates = workingDates.length > 24
        ? workingDates.sublist(workingDates.length - 24)
        : workingDates;

    final records = <AttendanceRecord>[];
    for (var dIdx = 0; dIdx < recentDates.length; dIdx++) {
      final date = recentDates[dIdx];
      final dateKey = AttendanceCalculator.formatDateKey(date);
      final monthKey = AttendanceCalculator.formatMonthKey(date);
      for (var tIdx = 0; tIdx < teachers.length; tIdx++) {
        final teacher = teachers[tIdx];
        AttendanceStatus status = AttendanceStatus.present;
        var remarks = '';
        var checkIn = '08:25';
        const checkOut = '15:30';

        final pattern = (dIdx * 7 + tIdx * 3) % 29;
        if (pattern == 2) {
          status = AttendanceStatus.late;
          checkIn = '09:08';
          remarks = 'Morning traffic delay';
        } else if (pattern == 5) {
          status = AttendanceStatus.casualLeave;
          checkIn = '';
          remarks = 'Personal family commitment';
        } else if (pattern == 11) {
          status = AttendanceStatus.medicalLeave;
          checkIn = '';
          remarks = 'Medical consultation';
        } else if (pattern == 17) {
          status = AttendanceStatus.halfDay;
          checkIn = '08:30';
          remarks = 'Afternoon leave approved';
        } else if (pattern == 23) {
          status = AttendanceStatus.onDuty;
          checkIn = '08:15';
          remarks = 'District curriculum workshop';
        } else if (pattern == 27) {
          status = AttendanceStatus.earnedLeave;
          checkIn = '';
          remarks = 'Planned leave';
        }

        records.add(
          AttendanceRecord(
            id: AttendanceRecord.buildId(
              ownerId: ownerId,
              academicYearId: yearId,
              teacherId: teacher.id,
              date: dateKey,
            ),
            ownerId: ownerId,
            academicYearId: yearId,
            teacherId: teacher.id,
            date: dateKey,
            monthKey: monthKey,
            status: status,
            checkInTime: checkIn,
            checkOutTime: status.countsAsPresence ? checkOut : '',
            remarks: remarks,
            markedBy: markedBy,
            updatedAt: nowIso,
          ),
        );
      }
    }

    return SampleSchoolSeed(
      academicYear: academicYear,
      teachers: teachers,
      holidays: holidays,
      records: records,
    );
  }
}
