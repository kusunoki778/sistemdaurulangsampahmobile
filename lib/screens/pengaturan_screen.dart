import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/api_client.dart';
import '../core/notifikasi.dart';
import '../core/sesi.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import '../widgets/ui_sukses.dart';
import 'chat_screen.dart';

/// Tab Pengaturan: foto profil, identitas akun, pilihan tampilan (terang,
/// gelap, atau ikuti sistem), lalu grup AKUN dan BANTUAN & LAINNYA, keluar
/// di kaki.
///
/// Hadiah login harian tidak lagi diatur di sini karena sudah menjadi misi
/// "Login Harian" yang diklaim dari halaman Misi.
///
/// Foto profil bisa diganti dengan tap avatar (kamera atau galeri); upload
/// multipart ke /auth/avatar. Akun Google menampilkan foto Google-nya.
class PengaturanScreen extends StatefulWidget {
  const PengaturanScreen({super.key});

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  Map<String, dynamic>? _user;
  bool _memuat = true;
  bool _sedangKeluar = false;
  bool _mengunggahFoto = false;
  String? _galat;
  ModeTampilan _modeTampilan = ModeTampilan.sistem;

  @override
  void initState() {
    super.initState();
    _muatModeTampilan();
    _muatUlang();
  }

  /// Baca pilihan tema tersimpan supaya tombol yang aktif sesuai kondisi.
  Future<void> _muatModeTampilan() async {
    final mode = await LivoraTheme.bacaModeTampilan();
    if (!mounted) return;
    setState(() => _modeTampilan = mode);
  }

  /// Terapkan pilihan tema lalu simpan agar dipakai lagi saat aplikasi dibuka.
  Future<void> _pilihModeTampilan(ModeTampilan mode) async {
    setState(() => _modeTampilan = mode);
    await LivoraTheme.simpanModeTampilan(mode);
  }

  Future<void> _muatUlang() async {
    setState(() {
      _memuat = _user == null;
      _galat = null;
    });

    try {
      final hasil = await Future.wait([ApiClient.get('/auth/me')]);
      if (!mounted) return;
      setState(() {
        _user = (hasil[0]['data']?['user'] ?? const {}) as Map<String, dynamic>;
        _memuat = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isAuthError) {
        await paksaLogout(context);
        return;
      }
      setState(() {
        _galat = e.message;
        _memuat = false;
      });
    }
  }

  // ------------------------------------------------------------------
  // Foto profil
  // ------------------------------------------------------------------

  Future<void> _gantiFoto() async {
    if (_mengunggahFoto) return;

    final pilihan = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 6),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Dari Galeri'),
              onTap: () => Navigator.pop(ctx, 'galeri'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil dengan Kamera'),
              onTap: () => Navigator.pop(ctx, 'kamera'),
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );

    if (pilihan == null || !mounted) return;

    final picker = ImagePicker();
    final XFile? file;
    try {
      file = await picker.pickImage(
        source: pilihan == 'kamera'
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
    } catch (_) {
      if (!mounted) return;
      tampilkanSnackbar(
        context,
        'Izin kamera/galeri ditolak. Aktifkan di pengaturan perangkat.',
        galat: true,
      );
      return;
    }
    if (file == null) return;

    setState(() => _mengunggahFoto = true);
    try {
      await ApiClient.postFile(
        '/auth/avatar',
        'foto',
        file.path,
        'foto_profil.${file.path.split('.').last}',
      );
      if (!mounted) return;
      hapticSukses();
      tampilkanSnackbar(context, 'Foto profil diperbarui.');
      await _muatUlang();
    } on ApiException catch (e) {
      if (!mounted) return;
      hapticGagal();
      tampilkanSnackbar(context, e.errorPertama, galat: true);
    } finally {
      if (mounted) setState(() => _mengunggahFoto = false);
    }
  }

  /// Buka asisten chat "Tanya Livora".
  Future<void> _bukaChat() async {
    await Navigator.push(context, halamanFade(const ChatScreen()));
  }

  // ------------------------------------------------------------------
  // Aksi setelan
  // ------------------------------------------------------------------

  Future<void> _editProfil() async {
    if (_user == null) return;

    final nama = TextEditingController(text: _user!['name']);
    final email = TextEditingController(text: _user!['email']);
    final telepon = TextEditingController(text: _user!['phone'] ?? '');

    final hasil = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah Data Diri'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nama,
                decoration: const InputDecoration(labelText: 'Nama'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: email,
                decoration: const InputDecoration(labelText: 'Email'),
                readOnly: true,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: telepon,
                decoration: const InputDecoration(labelText: 'Telepon'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (hasil != true || !mounted) return;

    try {
      await ApiClient.post(
        '/auth/profile',
        body: {'name': nama.text, 'phone': telepon.text},
      );

      if (mounted) {
        hapticSukses();
        tampilkanSnackbar(context, 'Data diri berhasil diperbarui.');
        _muatUlang();
      }
    } on ApiException catch (e) {
      if (mounted) {
        hapticGagal();
        tampilkanSnackbar(context, e.message, galat: true);
      }
    }
  }

  Future<void> _ubahSandi() async {
    final sandiLama = TextEditingController();
    final sandiBaru = TextEditingController();
    final sandiKonfirmasi = TextEditingController();
    String? galat;
    // Diambil SEBELUM dialog, hindari pakai context lintas async gap.
    final messenger = ScaffoldMessenger.of(context);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Ubah Kata Sandi'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: sandiLama,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Kata Sandi Lama',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: sandiBaru,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Kata Sandi Baru',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: sandiKonfirmasi,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Konfirmasi Kata Sandi Baru',
                  ),
                ),
                if (galat != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    galat!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                if (sandiBaru.text != sandiKonfirmasi.text) {
                  hapticGagal();
                  setState(() => galat = 'Kata sandi baru tidak sesuai');
                  return;
                }

                try {
                  await ApiClient.post(
                    '/auth/change-password',
                    body: {
                      'password_lama': sandiLama.text,
                      'password_baru': sandiBaru.text,
                    },
                  );

                  if (!ctx.mounted) return;
                  hapticSukses();
                  Navigator.pop(ctx);
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Kata sandi berhasil diubah.'),
                      backgroundColor: LivoraTheme.snackBar,
                    ),
                  );
                } on ApiException catch (e) {
                  hapticGagal();
                  setState(() => galat = e.message);
                }
              },
              child: const Text('Ubah'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _keluar() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu perlu masuk lagi untuk melanjutkan menggunakan Livora.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: LivoraTheme.bahaya),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (yakin != true || !mounted) return;

    setState(() => _sedangKeluar = true);
    await lepasNotifikasi();
    try {
      await ApiClient.post('/auth/logout');
    } catch (_) {
      // Token mungkin sudah mati - tetap lanjut keluar secara lokal.
    }
    if (!mounted) return;
    await paksaLogout(context);
  }

  // ------------------------------------------------------------------
  // Hadiah login mingguan (dipindah dari beranda)
  // ------------------------------------------------------------------

  // ------------------------------------------------------------------
  // Bangun UI
  // ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LivoraTheme.latar,
      body: _memuat
          ? const Memuat()
          : _galat != null
          ? TampilanGalat(pesan: _galat!, onCobaLagi: _muatUlang)
          : ListView(
              padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
              children: [
                _heroPengaturan(),
                const SizedBox(height: 20),
                _grupTampilan(),
                const SizedBox(height: 18),
                _grup('AKUN', [
                  _itemMenu(
                    Icons.edit_outlined,
                    'Ubah Data Diri',
                    'Nama dan telepon akunmu',
                    _editProfil,
                  ),
                  _itemMenu(
                    Icons.lock_outline,
                    'Ubah Kata Sandi',
                    'Tingkatkan keamanan akun',
                    _ubahSandi,
                  ),
                ]),
                const SizedBox(height: 18),
                _grup('BANTUAN & LAINNYA', [
                  _itemMenu(
                    Icons.chat_bubble_outline,
                    'Hubungi Livora',
                    'Tanya apa saja lewat asisten Livora',
                    _bukaChat,
                  ),
                  _itemMenu(
                    Icons.privacy_tip_outlined,
                    'Kebijakan Privasi',
                    'Penggunaan data & hak pengguna',
                    _tampilkanKebijakan,
                  ),
                ]),
                const SizedBox(height: 18),
                _grupKeluar(),
                const SizedBox(height: 20),
                Center(
                  child: Text(
                    'Livora v1.0.0',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: LivoraTheme.teksPucat,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  /// Hero terang bersih: kartu profil putih + avatar + badge member hijau muda.
  Widget _heroPengaturan() {
    final nama = ((_user?['name'] ?? 'Member') as String).trim();
    final username = (_user?['username'] ?? '-') as String;
    final email = (_user?['email'] ?? '') as String;
    final fotoUrl = (_user?['foto_url'] ?? '') as String;
    final member = (_user?['status_member'] ?? 'Bronze') as String;
    final inisial = nama.isNotEmpty ? nama[0].toUpperCase() : 'L';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 4),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        decoration: BoxDecoration(
          color: LivoraTheme.permukaan,
          borderRadius: BorderRadius.circular(LivoraTheme.radiusXl),
          border: Border.all(color: LivoraTheme.garis),
          boxShadow: LivoraTheme.bayanganKartu(),
        ),
        child: Column(
          children: [
            // Avatar besar: tap = ganti foto (kamera / galeri).
            GestureDetector(
              onTap: _gantiFoto,
              child: Stack(
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: LivoraTheme.hijauMuda,
                      border: Border.all(
                        color: LivoraTheme.hijau.withValues(alpha: 0.35),
                        width: 2,
                      ),
                    ),
                    child: ClipOval(
                      child: fotoUrl.isNotEmpty
                          ? Image.network(
                              fotoUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const _AvatarInisial(inisial: 'L'),
                            )
                          : _AvatarInisial(inisial: inisial),
                    ),
                  ),
                  if (_mengunggahFoto)
                    Positioned.fill(
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: LivoraTheme.hijau,
                        ),
                      ),
                    )
                  else
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: LivoraTheme.hijau,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: LivoraTheme.permukaan,
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.photo_camera_outlined,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              nama,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: LivoraTheme.teks,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
              decoration: BoxDecoration(
                color: LivoraTheme.hijauMuda,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '@$username · $member',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: LivoraTheme.hijauTua,
                ),
              ),
            ),
            if (email.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: LivoraTheme.teksSekunder,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Satu grup setelan: judul micro kapital + kartu berisi menu.
  /// Grup pilihan tampilan: Terang, Gelap, atau Ikuti Sistem.
  ///
  /// Pilihan disimpan di perangkat sehingga tidak berubah saat aplikasi
  /// dibuka lagi, dan berlaku untuk seluruh layar karena palet Livora dibaca
  /// dari satu sumber warna.
  Widget _grupTampilan() {
    Widget pilihan(ModeTampilan mode, IconData ikon, String judul) {
      final aktif = _modeTampilan == mode;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Material(
            color: aktif ? LivoraTheme.hijauMuda : LivoraTheme.permukaan,
            borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
            child: InkWell(
              borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
              onTap: () => _pilihModeTampilan(mode),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
                  border: Border.all(
                    color: aktif ? LivoraTheme.hijau : LivoraTheme.garis,
                    width: aktif ? 1.6 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      ikon,
                      size: 20,
                      color: aktif ? LivoraTheme.hijau : LivoraTheme.teksSekunder,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      judul,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: aktif ? LivoraTheme.hijau : LivoraTheme.teks,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 8),
            child: Text(
              'TAMPILAN',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
                color: LivoraTheme.teksPucat,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
              boxShadow: LivoraTheme.bayanganKartu(),
            ),
            child: Material(
              color: LivoraTheme.permukaan,
              borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
              child: Row(
                children: [
                  pilihan(ModeTampilan.terang, Icons.light_mode_outlined, 'Terang'),
                  pilihan(ModeTampilan.gelap, Icons.dark_mode_outlined, 'Gelap'),
                  pilihan(
                    ModeTampilan.sistem,
                    Icons.settings_brightness_outlined,
                    'Ikuti Sistem',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _grup(String judul, List<Widget> items) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 8),
            child: Text(
              judul,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
                color: LivoraTheme.teksPucat,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
              boxShadow: LivoraTheme.bayanganKartu(),
            ),
            child: Material(
              color: LivoraTheme.permukaan,
              borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
              child: Column(children: items),
            ),
          ),
        ],
      ),
    );
  }

  /// Grup keluar, kartu merah redup, terpisah dari setelan biasa.
  Widget _grupKeluar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
          boxShadow: LivoraTheme.bayanganKartu(),
        ),
        child: Material(
          color: LivoraTheme.permukaan,
          borderRadius: BorderRadius.circular(LivoraTheme.radiusBesar),
          child: _itemMenuKeluar(),
        ),
      ),
    );
  }

  Widget _itemMenu(
    IconData ikon,
    String judul,
    String keterangan,
    VoidCallback onTap,
  ) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: LivoraTheme.hijauMuda,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(ikon, color: LivoraTheme.hijau, size: 20),
      ),
      title: Text(
        judul,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: LivoraTheme.teks,
        ),
      ),
      subtitle: Text(
        keterangan,
        style: TextStyle(fontSize: 11.5, color: LivoraTheme.teksPucat),
      ),
      trailing: Icon(Icons.chevron_right, color: LivoraTheme.teksPucat),
      onTap: onTap,
    );
  }

  /// Dialog kebijakan privasi ringkas, tanpa tautan eksternal palsu.
  Future<void> _tampilkanKebijakan() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kebijakan Privasi'),
        content: SingleChildScrollView(
          child: Text(
            'Livora mengumpulkan data akun (nama, email, telepon), foto '
            'profil, serta catatan transaksi setor sampah dan koin.\n\n'
            'Data hanya dipakai untuk menjalankan layanan bank sampah: '
            'pencatatan setoran, penilaian koin, penukaran reward, dan '
            'pencairan dana. Data tidak dijual atau dibagikan ke pihak '
            'ketiga untuk iklan.\n\n'
            'Kamu dapat meminta penghapusan akun beserta datanya dengan '
            'menghubungi admin Livora.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.6,
              color: LivoraTheme.teksSekunder,
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  Widget _itemMenuKeluar() {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: LivoraTheme.bahayaMuda,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.logout, color: LivoraTheme.bahaya, size: 20),
      ),
      title: Text(
        'Keluar',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: LivoraTheme.bahaya,
        ),
      ),
      subtitle: Text(
        'Keluar dari akun ini',
        style: TextStyle(fontSize: 11.5, color: LivoraTheme.teksPucat),
      ),
      trailing: _sedangKeluar
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(Icons.chevron_right, color: LivoraTheme.teksPucat),
      onTap: _sedangKeluar ? null : _keluar,
    );
  }
}

/// Avatar fallback: huruf awal nama di atas warna putih dutekan halus.
class _AvatarInisial extends StatelessWidget {
  final String inisial;

  const _AvatarInisial({required this.inisial});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: LivoraTheme.hijauMuda,
      alignment: Alignment.center,
      child: Text(
        inisial,
        style: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w900,
          color: LivoraTheme.hijauTua,
        ),
      ),
    );
  }
}
