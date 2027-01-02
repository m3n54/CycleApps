import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/date_key.dart';
import '../domain/day_entry.dart';

class DayRepository {
  DayRepository(this._db);
  final FirebaseFirestore _db;

  static const maxNoteCodePoints = 2000;

  static String _truncateCodePoints(String raw, int max) {
    final runes = raw.runes;
    if (runes.length <= max) return raw;
    return String.fromCharCodes(runes.take(max));
  }

  CollectionReference<Map<String, dynamic>> _days(String profileId) =>
      _db.collection('profiles').doc(profileId).collection('days');

  /// Memantau entri harian; jika [sinceDateKey] diisi, hanya menarik rentang
  /// tanggal mulai dari batas tersebut agar riwayat multi-tahun tetap ringan.
  Stream<List<DayEntry>> watchAll(
    String profileId, {
    String? sinceDateKey,
  }) {
    Query<Map<String, dynamic>> query = _days(profileId);
    if (sinceDateKey != null && sinceDateKey.isNotEmpty) {
      query = query.where('date', isGreaterThanOrEqualTo: sinceDateKey);
    }
    return query.snapshots().map((q) {
      final result = <DayEntry>[];
      for (final d in q.docs) {
        final entry = DayEntry.fromMap(d.data(), fallbackDate: d.id);
        if (tryParseDateKey(entry.date) != null) {
          result.add(entry);
        }
      }
      return result;
    });
  }

  /// Mengambil satu dokumen harian secara langsung (digunakan untuk tanggal > 550 hari
  /// di luar jendela stream aktif agar data historis tidak tertimpa kosong).
  Future<DayEntry?> fetchDay({
    required String profileId,
    required String date,
  }) async {
    final snap = await _days(profileId).doc(date).get();
    if (!snap.exists || snap.data() == null) return null;
    return DayEntry.fromMap(snap.data()!, fallbackDate: date);
  }

  /// Satu dokumen per tanggal, ditulis utuh → last-write-wins.
  /// PENTING: saat offline Future ini baru selesai setelah tersinkron;
  /// pemanggil di UI harus memakai `unawaited(...)`.
  Future<void> saveDay({
    required String profileId,
    required String uid,
    required DayEntry entry,
  }) {
    final ref = _days(profileId).doc(entry.date);
    final sanitizedNote = _truncateCodePoints(entry.note, maxNoteCodePoints);
    final sanitizedEntry = sanitizedNote == entry.note
        ? entry
        : entry.copyWith(note: sanitizedNote);
    if (sanitizedEntry.isEmpty) return ref.delete();
    return ref.set({
      ...sanitizedEntry.toMap(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Menyetel status misi self-care secara idempoten dan ramah offline
  /// memakai `FieldValue.arrayUnion` / `arrayRemove` tanpa `runTransaction`,
  /// sehingga tetap berjalan saat offline dan tidak menimpa log haid/catatan.
  Future<void> setSelfCareMission({
    required String profileId,
    required String uid,
    required String date,
    required String missionId,
    required bool completed,
    DayEntry? existingEntry,
  }) async {
    final ref = _days(profileId).doc(date);
    if (existingEntry != null) {
      final nextCompleted = {...existingEntry.selfCareCompleted};
      if (completed) {
        nextCompleted.add(missionId);
      } else {
        nextCompleted.remove(missionId);
      }
      final next = existingEntry.copyWith(selfCareCompleted: nextCompleted);
      if (next.isEmpty) {
        await ref.delete();
        return;
      }
      try {
        await ref.update({
          'selfCareCompleted': completed
              ? FieldValue.arrayUnion([missionId])
              : FieldValue.arrayRemove([missionId]),
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return;
      } on FirebaseException catch (e) {
        if (e.code != 'not-found') rethrow;
      }
    }

    if (!completed) {
      try {
        await ref.update({
          'selfCareCompleted': FieldValue.arrayRemove([missionId]),
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } on FirebaseException catch (e) {
        if (e.code != 'not-found') rethrow;
      }
      return;
    }
    final fresh = DayEntry(date: date, selfCareCompleted: {missionId});
    await ref.set({
      ...fresh.toMap(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Toggle misi self-care secara offline-safe. Jika [existingEntry] tidak
  /// diberikan, baca snapshot lokal/cache terlebih dahulu sebelum memanggil [setSelfCareMission].
  Future<void> toggleSelfCareMission({
    required String profileId,
    required String uid,
    required String date,
    required String missionId,
    DayEntry? existingEntry,
  }) async {
    DayEntry? current = existingEntry;
    if (current == null) {
      final snap = await _days(profileId).doc(date).get();
      if (snap.exists && snap.data() != null) {
        current = DayEntry.fromMap(snap.data()!, fallbackDate: date);
      }
    }
    final isCurrentlyDone =
        current?.selfCareCompleted.contains(missionId) ?? false;
    await setSelfCareMission(
      profileId: profileId,
      uid: uid,
      date: date,
      missionId: missionId,
      completed: !isCurrentlyDone,
      existingEntry: current,
    );
  }
}
