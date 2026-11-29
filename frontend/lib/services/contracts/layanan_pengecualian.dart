/// Pengecualian standar dari lapisan layanan untuk ditampilkan ke pengguna.
class LayananPengecualian implements Exception {
  final String pesan;

  const LayananPengecualian(this.pesan);

  @override
  String toString() => pesan;
}
