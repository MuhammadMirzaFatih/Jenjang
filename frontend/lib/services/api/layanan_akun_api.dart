import '../../models/pengguna.dart';
import '../contracts/layanan_akun.dart';
import '../contracts/layanan_pengecualian.dart';
import 'klien_api.dart';

/// Implementasi layanan akun dan autentikasi yang terhubung ke REST API.
class LayananAkunApi implements LayananAkun {
  final KlienApi _klien;

  LayananAkunApi(this._klien);

  @override
  Future<Pengguna> masuk({
    required String email,
    required String kataSandi,
  }) async {
    final data = await _klien.post(
      '/akun/masuk',
      butuhToken: false,
      body: {
        'email': email.trim(),
        'kata_sandi': kataSandi,
      },
    );
    final token = data['token'] as String?;
    if (token == null || token.isEmpty) {
      throw const LayananPengecualian('Token sesi tidak diterima dari server.');
    }
    await _klien.simpanToken(token);
    return Pengguna.dariJson(data['pengguna'] as Map<String, dynamic>);
  }

  @override
  Future<Pengguna> daftar({
    required String nama,
    required String email,
    required String kataSandi,
  }) async {
    final data = await _klien.post(
      '/akun/daftar',
      butuhToken: false,
      body: {
        'nama': nama.trim(),
        'email': email.trim(),
        'kata_sandi': kataSandi,
      },
    );
    final token = data['token'] as String?;
    if (token == null || token.isEmpty) {
      throw const LayananPengecualian('Token sesi tidak diterima dari server.');
    }
    await _klien.simpanToken(token);
    return Pengguna.dariJson(data['pengguna'] as Map<String, dynamic>);
  }

  @override
  Future<Pengguna?> ambilSesiAktif() async {
    final token = await _klien.bacaToken();
    if (token == null || token.isEmpty) {
      return null;
    }

    try {
      final data = await _klien.get('/akun/saya');
      final penggunaJson = data['pengguna'];
      if (penggunaJson is Map<String, dynamic>) {
        return Pengguna.dariJson(penggunaJson);
      }
      return null;
    } on LayananPengecualian {
      // Jika token tidak valid atau kedaluwarsa, bersihkan token lokal.
      await _klien.hapusToken();
      return null;
    }
  }

  @override
  Future<Pengguna> ubahNama(String namaBaru) async {
    final data = await _klien.put(
      '/akun/nama',
      body: {'nama': namaBaru.trim()},
    );
    return Pengguna.dariJson(data['pengguna'] as Map<String, dynamic>);
  }

  @override
  Future<void> gantiKataSandi({
    required String kataSandiLama,
    required String kataSandiBaru,
  }) async {
    await _klien.put(
      '/akun/sandi',
      body: {
        'kata_sandi_lama': kataSandiLama,
        'kata_sandi_baru': kataSandiBaru,
      },
    );
  }

  @override
  Future<void> keluar() async {
    await _klien.hapusToken();
  }
}
