import '../../domain/cycle_predictor.dart';

const cycleDisclaimer =
    'Prediksi hanya perkiraan berdasarkan riwayat, bukan alat kontrasepsi atau diagnosis medis.';

String predictionSummary(
  CyclePrediction prediction,
  DateTime today, {
  bool isPartner = false,
  String ownerName = '',
}) {
  final days = prediction.daysUntilNext(today);
  if (days == null) {
    if (isPartner) {
      final name = ownerName.trim().isEmpty ? 'Pasanganmu' : ownerName.trim();
      return 'Menunggu $name mencatat haid pertama untuk menampilkan prediksi.';
    }
    return 'Catat haid pertama untuk melihat prediksi.';
  }
  if (days > 0) return 'Haid berikutnya dalam $days hari';
  if (days == 0) return 'Haid diperkirakan mulai hari ini';
  return 'Haid terlambat ${-days} hari';
}
