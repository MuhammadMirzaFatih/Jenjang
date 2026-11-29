import '../../models/karier.dart';

/// Kontrak layanan pemilihan target karier pengguna.
abstract class LayananKarier {
  Future<List<Karier>> ambilDaftarKarier();

  Future<Karier> ambilDetailKarier(int karierId);

  Future<TargetKarierPengguna?> ambilTargetAktif();

  Future<TargetKarierPengguna> pilihTargetKarier(int karierId);
}
