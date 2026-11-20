# Pointer Audit Mobile App Livora

Dokumen audit mobile yang menjadi sumber utama adalah [auditmobile.md](auditmobile.md).

Agent yang mengerjakan mobile wajib membaca `auditmobile.md` sebelum mengubah navigasi, UI/UX, reward, wallet, streak, QR, autentikasi, notifikasi, atau integrasi pencairan.

Cabang reward wajib mengikuti aturan berikut:

- `barang` berarti hadiah fisik dan memakai QR Pengambilan Hadiah.
- `voucher` berarti voucher digital dan tidak memakai QR pengambilan fisik.
- `saldo_digital` berarti saldo digital yang sudah terhubung ke pencairan nyata lewat Xendit.
- Gunakan label `Hadiah Fisik`, `Voucher Digital`, dan `Saldo Digital`. Jangan gunakan label umum `Digital`.
- Midtrans tidak digunakan karena Midtrans adalah kanal menerima pembayaran, bukan pengirim dana.
- Pencairan nyata memakai Xendit Payouts v3: koin ditahan saat pengajuan, dipotong permanen saat status `SUCCEEDED`, dan dikembalikan bila payout gagal.

Aturan istilah yang wajib dijaga di seluruh layar aplikasi:

- Gunakan `koin`, bukan `poin` atau `Koin Eco`.
- Gunakan `member`, bukan `anggota` atau `user`.
- Gunakan `QR Pengambilan Hadiah`, bukan `pengambilan` atau `QR Pengambilan Hadiah`.
- Gunakan `pencairan`, bukan `payout`.
- Gunakan `Saldo Rupiah` untuk uang internal Livora, dan `DANA` hanya sebagai nama merek.
- Gunakan `lokasi Livora`, bukan `tempat jemput`.
- Gunakan sapaan `kamu`, bukan `Anda`.
- Tidak ada emoji dan em dash di teks yang dilihat member.

Peran yang tidak boleh tertukar:

- `petugas` menimbang sampah di lokasi Livora.
- `admin` memverifikasi setoran, penukaran reward, dan pencairan di CMS.

Completion criteria: perubahan mobile selesai hanya jika alur reward, status, label, dan pesan pengguna konsisten dengan tipe reward tersebut serta `flutter analyze` dan build target yang relevan berhasil.
