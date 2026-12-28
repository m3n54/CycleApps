import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/date_key.dart';
import '../domain/day_entry.dart';

class DayRepository {
  DayRepository(this._db);
  final FirebaseFirestore _db;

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
    if (entry.isEmpty) return ref.delete();
    return ref.set({
      ...entry.toMap(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Toggle misi self-care secara atomik melalui transaksi Firestore agar tidak
  /// menimpa data haid/gejala/catatan saat cold-start atau tap beruntun.
  Future<void> toggleSelfCareMission({
    required String profileId,
    required String uid,
    required String date,
    required String missionId,
  }) async {
    final ref = _days(profileId).doc(date);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final current = snap.exists && snap.data() != null
          ? DayEntry.fromMap(snap.data()!, fallbackDate: date)
          : DayEntry(date: date);
      final updatedCompleted = {...current.selfCareCompleted};
      if (updatedCompleted.contains(missionId)) {
        updatedCompleted.remove(missionId);
      } else {
        updatedCompleted.add(missionId);
      }
      final next = current.copyWith(selfCareCompleted: updatedCompleted);
      if (next.isEmpty) {
        if (snap.exists) tx.delete(ref);
      } else {
        tx.set(ref, {
          ...next.toMap(),
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }
}
