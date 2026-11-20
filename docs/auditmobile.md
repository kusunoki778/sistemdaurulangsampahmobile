# Kesimpulan Final Mobile App Livora

## 1. Konsep utama

Livora Mobile adalah aplikasi pengguna/member untuk:

- Setor sampah melalui QR.
- Mendapatkan koin Eco Livora.
- Mengikuti streak, misi, dan kuis.
- Menukar koin dengan reward.
- Melihat wallet dan riwayat transaksi.
- Menerima notifikasi.
- Mendapatkan edukasi lingkungan.

Admin tetap menggunakan CMS Web. Mobile tidak perlu memiliki fitur admin.

---

## 2. Navigasi utama

Gunakan empat tab utama agar tidak terlalu ramai:

Beranda | Setor | Reward | Pengaturan

### Beranda

Berisi:

- Sapaan pengguna.
- Saldo koin.
- Tombol utama Setor Sampah.
- Streak klaim harian.
- Progress misi.
- Reward rekomendasi.
- Ringkasan dampak lingkungan.
- Aktivitas terbaru.
- Notifikasi.
- Tombol Tanya Livora.

### Setor

Berisi:

- Scan QR setor.
- Input token manual sebagai fallback.
- Riwayat setor.
- Status transaksi.
- Detail jenis sampah.
- Jumlah koin.
- Struk setoran.

### Reward

Berisi:

- Katalog reward.
- Filter barang, voucher, dan saldo.
- Detail reward.
- Penukaran koin.
- Riwayat klaim reward.
- Scan QR pengambilan reward.
- Status proses reward.

### Pengaturan

Berisi:

- Profil pengguna.
- Foto/avatar.
- Streak lengkap 7 hari.
- Notifikasi.
- Ubah password.
- Bantuan.
- Chat Livora.
- Logout.

Wallet dan riwayat transaksi dapat diakses dari Beranda atau halaman Reward agar navigasi tetap sederhana.

---

## 3. Prinsip UI/UX

Mobile harus terasa seperti aplikasi consumer yang sederhana, bukan dashboard administratif.

Prinsip utama:

- Satu aksi utama per layar.
- Tombol setor harus paling mudah ditemukan.
- Bahasa harus sederhana dan tidak teknis.
- Status transaksi harus mudah dipahami.
- Jangan terlalu banyak modal/dialog.
- Gunakan skeleton loading untuk data penting.
- Semua error memiliki tombol Coba Lagi.
- Semua empty state menjelaskan tindakan berikutnya.
- Gunakan haptic feedback dan animasi ringan.
- Pastikan tombol mudah ditekan.
- Pastikan desain tetap nyaman pada layar kecil.
- Mendukung text scaling dan accessibility.

---

## 4. Struktur Beranda

Urutan tampilan yang disarankan:

Halo, Fadhil 👋

Saldo kamu
1.250 koin

[ Setor Sampah ]

🔥 Streak 4 hari
Hari ini +25 koin
Besok +30 koin
[ Klaim sekarang ]

Misi minggu ini
3 dari 5 setoran

Reward yang bisa kamu tukar

Dampak lingkungan
12,5 kg sampah terkumpul

Aktivitas terbaru

Daily streak harus terlihat di Beranda, tidak hanya disimpan di Pengaturan.

---

## 5. Warna dan visual

Palet warna Livora sudah sesuai dengan konsep lingkungan dan reward.

### Warna utama

Hijau utama       #2E7D32
Hijau hero        #23632A
Hijau tua         #1E4B21
Hijau muda        #EBF3EB
Kuning koin       #F9A825
Latar koin        #FFF2D2
Teks utama        #17291A
Teks sekunder     #76877A
Background        #F3F5F2
Surface           #FFFFFF
Bahaya            #C62828
Peringatan        #EF6C00
Info              #2563EB

### Aturan penggunaan

- Hijau digunakan untuk brand, CTA utama, dan status berhasil.
- Kuning hanya digunakan untuk koin, reward, dan highlight penting.
- Merah hanya digunakan untuk error, pembatalan, dan tindakan berisiko.
- Biru digunakan untuk informasi.
- Jangan menggunakan terlalu banyak warna dalam satu layar.
- Status tidak boleh dibedakan hanya berdasarkan warna; tambahkan teks atau ikon.

Font utama:

Plus Jakarta Sans

Palet tidak perlu diganti. Fokus berikutnya adalah konsistensi spacing, typography, state, dan komponen.

---

## 6. Alur setor sampah

User membuka Setor
↓
User scan QR dari admin
↓
Backend memvalidasi QR
↓
User melihat rincian sampah dan estimasi koin
↓
User mengonfirmasi
↓
Setoran diproses
↓
Koin masuk ke wallet
↓
User melihat struk

Status yang ditampilkan ke user:

Menunggu konfirmasi
Berhasil
Dibatalkan
QR kedaluwarsa

User tidak perlu menginput berat sampah karena berat ditentukan admin di lokasi.

---

## 7. Alur reward fisik

User memilih reward
↓
User melihat harga dan stok
↓
User mengonfirmasi penukaran
↓
Koin ditahan
↓
Kupon reward dibuat
↓
User datang ke titik Livora
↓
Admin menerbitkan QR reward
↓
User scan QR
↓
Koin dipotong permanen
↓
Status menjadi selesai
↓
Struk reward dibuat

Status reward:

Pending
Siap diambil
Selesai
Dibatalkan
Kedaluwarsa

---

## 8. Alur tukar koin menjadi saldo digital (SUDAH DIIMPLEMENTASIKAN)

Bagian ini sudah dikerjakan. Ada dua pilihan yang tersedia untuk member di aplikasi, keduanya minimal 100 koin atau setara Rp 10.000.

### Mode 1: Saldo Rupiah

Menukar koin menjadi Saldo Rupiah internal Livora.

```text
Member memiliki minimal 100 koin
-> Member memilih Tukar ke Saldo Rupiah
-> Backend memvalidasi saldo dan memotong koin
-> Saldo Rupiah internal bertambah
-> Struk diterbitkan
```

Saldo Rupiah adalah uang internal Livora, bukan saldo DANA dan bukan rekening bank. Label `Uji Coba` dipakai selama masa demo, dan aplikasi tidak boleh menjanjikan pencairan ke uang asli dari mode ini.

### Mode 2: E-wallet (DANA) lewat Xendit

Mengirim uang nyata ke e-wallet member.

```text
Member memilih pencairan ke DANA
-> Member mengisi nomor tujuan dan nama pemilik
-> Backend memvalidasi tujuan dan menghitung nominal dari jumlah koin
-> Koin ditahan (hold), saldo belum dipotong
-> Backend memanggil Xendit Payouts
-> Xendit mengirim webhook
-> SUCCEEDED: koin dipotong permanen, struk dibuat
-> FAILED/REJECTED/REVERSED/EXPIRED/CANCELLED: koin dikembalikan penuh
```

Keputusan penting pada alur ini:

- **Koin ditahan, bukan langsung dipotong.** Kalau nominal langsung dipotong lalu dikembalikan saat gagal, ledger akan berisi dua entri untuk satu niat transaksi dan riwayat member jadi membingungkan.
- **Nominal selalu dihitung backend** dengan rumus `jumlah_koin x 100`. Form di aplikasi hanya mengirim jumlah koin, tidak pernah nominal rupiah. Ini menutup celah member mengubah nominal dari sisi klien.
- **Istilah yang tampil ke member adalah `pencairan`**, bukan `payout` atau `disbursement`. Istilah teknis tetap dipakai di kode dan dokumen, tetapi tidak di layar aplikasi.
- **Xendit disebut minimal sekali** supaya member paham ke mana uangnya dikirim. Kata `sandbox` tidak pernah ditampilkan ke member.
- **Alur ini tidak meminta form ulang.** Setelah pengajuan dibuat, aplikasi hanya menampilkan status dan menunggu webhook. Member tidak mengisi ulang data tujuan.

Midtrans tidak digunakan sama sekali karena Midtrans adalah kanal menerima pembayaran, bukan pengirim dana.

### Konsistensi istilah yang wajib dijaga di mobile

| Istilah baku | Jangan dipakai |
|---|---|
| `koin` | `poin`, `Koin Eco` |
| `member` | `anggota`, `user` |
| `QR Pengambilan Hadiah` | `QR Pengambilan Hadiah`, `pengambilan` |
| `pencairan` | `payout` |
| `Saldo Rupiah` | `Dana` |
| `DANA` | `dana` |
| `lokasi Livora` | `tempat jemput` |
| `kamu` | `Anda` |

Tidak ada emoji dan em dash di seluruh teks aplikasi. Emoji tidak konsisten rendering-nya di Android lama, dan em dash sering salah tampil.

---

## 9. Gamifikasi

Gamifikasi yang dipertahankan:

### Daily streak

- Hadiah Hari 1 sampai Hari 7.
- Hadiah meningkat.
- Reset jika user bolong.
- Ringkasan streak tampil di Beranda.
- Kalender lengkap tampil di detail streak.
- Backend harus mencegah double claim.

### Misi

Contoh:

- Setor 2 kali dalam seminggu.
- Setor minimal 5 kg.
- Selesaikan 3 kuis.
- Login 5 hari berturut-turut.

### Kuis

- Kuis harian.
- Pembahasan jawaban.
- Bonus koin.
- Riwayat hasil.

### Badge

Tambahkan setelah sistem utama stabil:

- Setoran Pertama.
- Streak 7 Hari.
- 10 Kg Sampah Terkumpul.
- Penjaga Plastik.
- Member Konsisten.

Leaderboard belum perlu ditambahkan karena akan menambah kompleksitas dan tekanan kompetitif.

---

## 10. Struktur sistem mobile

Struktur folder yang disarankan:

lib/
├── main.dart
├── core/
│   ├── api_client.dart
│   ├── sesi.dart
│   ├── theme.dart
│   ├── format.dart
│   ├── notifikasi.dart
│   └── klaim_harian.dart
├── screens/
│   ├── auth/
│   ├── beranda_screen.dart
│   ├── home_shell.dart
│   ├── setor_screen.dart
│   ├── scan_setor_screen.dart
│   ├── konfirmasi_setor_screen.dart
│   ├── reward_screen.dart
│   ├── reward_detail_screen.dart
│   ├── wallet_screen.dart
│   ├── misi_screen.dart
│   ├── kuis_screen.dart
│   ├── notifikasi_screen.dart
│   └── pengaturan_screen.dart
└── widgets/
    ├── ui.dart
    ├── ui_sukses.dart
    └── kalender_klaim.dart

Pembagian ini sudah cukup baik untuk skala Livora. Tidak perlu menambahkan arsitektur yang terlalu kompleks sebelum aplikasi membesar.

---

## 11. Keamanan mobile

Hal yang wajib:

- Token disimpan menggunakan secure storage.
- Secret API key tidak boleh masuk ke mobile.
- Semua request menggunakan HTTPS.
- Validasi tetap dilakukan backend.
- Tombol transaksi memiliki proteksi double tap.
- QR harus memiliki expiry dan one-time use.
- Error tidak menampilkan detail internal server.
- Nomor e-wallet/rekening ditampilkan dengan masking.
- Logout menghapus token dan mendaftarkan penghapusan FCM token.
- Tidak menganggap data dari mobile sebagai data terpercaya.

---

## 12. Status implementasi saat ini

Fitur yang sudah terlihat tersedia:

- Login dan register.
- Google Login.
- Secure storage token.
- Home.
- Wallet.
- Setor QR.
- Reward.
- QR reward.
- Daily streak.
- Misi.
- Kuis.
- Chat.
- FCM notification.
- Profil dan avatar.
- Ubah password.
- Payout sandbox.

Status realistis:

Fungsionalitas     85-90%
UI/UX              75-80%
Integrasi API      80%
QA device          Masih perlu validasi
Production ready   Sekitar 60-70%

---

## 13. Checklist sebelum dianggap selesai

### Fungsional

- [ ] Login/register berhasil.
- [ ] Google Login berhasil.
- [ ] Scan QR setor berhasil.
- [ ] QR expired ditolak.
- [ ] Koin hanya masuk satu kali.
- [ ] Daily streak tidak bisa double claim.
- [ ] Reward fisik bisa diklaim.
- [ ] Koin reward dapat dikembalikan saat gagal.
- [ ] QR reward hanya dapat digunakan user yang benar.
- [ ] Kuis dan misi dapat diklaim.
- [ ] Notifikasi FCM diterima.
- [ ] Logout membersihkan sesi.

### UI/UX

- [ ] Loading state konsisten.
- [ ] Empty state tersedia.
- [ ] Error memiliki tombol retry.
- [ ] Status transaksi mudah dipahami.
- [ ] Streak terlihat di Beranda.
- [ ] Tombol utama mudah ditemukan.
- [ ] Semua layar nyaman di layar kecil.
- [ ] Text scaling tidak merusak layout.
- [ ] Kontras warna cukup.
- [ ] Animasi tidak berlebihan.

### Teknis

- [ ] flutter analyze bersih.
- [ ] flutter test berhasil.
- [ ] Android debug build berhasil.
- [ ] Android release build diuji.
- [ ] Firebase diuji.
- [ ] Google Login diuji.
- [ ] API production diuji.
- [ ] Secret tidak tersimpan di repository.
- [ ] Folder mobile sudah di-commit ke Git.

---

## Kesimpulan

Mobile Livora tidak perlu ditambah banyak fitur lagi. Fitur utamanya sudah cukup:

Setor sampah
↓
Dapat koin
↓
Jaga streak
↓
Selesaikan misi/kuis
↓
Tukar reward
↓
Lihat dampak lingkungan

Fokus berikutnya adalah:

1. Menyelesaikan validasi build dan device.
2. Memastikan semua alur API benar-benar berjalan.
3. Memperbaiki proteksi double claim dan double transaction.
4. Menampilkan streak lebih jelas di Beranda.
5. Menyempurnakan loading, error, empty state, dan status transaksi.
6. Menggunakan Xendit Payout hanya jika benar-benar membutuhkan transfer uang nyata.
7. Untuk demo, menggunakan saldo simulasi atau Xendit Test Mode.

Dengan struktur ini, mobile Livora akan tetap sederhana, mudah dipahami, konsisten secara visual, dan cukup kuat secara fungsional tanpa menjadi terlalu kompleks.

---

## 14. Aturan konsistensi reward

Mobile wajib membedakan tipe reward berikut:

- `Hadiah Fisik`: barang yang diambil di titik Livora dan diselesaikan melalui QR.
- `Voucher Digital`: voucher yang diproses sebagai reward digital, tanpa QR pengambilan fisik.
- `Saldo Digital Simulasi`: konversi koin ke saldo internal demo, bukan uang nyata.

Jangan menampilkan semua tipe non-fisik hanya sebagai `Digital` karena voucher dan saldo memiliki alur berbeda.

Untuk saldo simulasi:

- Gunakan label `Tukar Koin ke Saldo Simulasi`.
- Gunakan label `Tujuan Saldo` atau `Tujuan Simulasi`, bukan `Metode Pembayaran`.
- Tampilkan peringatan bahwa tidak ada uang nyata yang dikirim.
- Jangan membuat user merasa sedang membayar untuk menerima reward.

Jika kode masih memiliki layar atau endpoint Midtrans sandbox untuk alur payout, tandai sebagai pekerjaan migrasi/cleanup. Midtrans Snap tidak boleh diposisikan sebagai mekanisme pengiriman saldo kepada user. Untuk demo gunakan saldo simulasi internal atau provider payout test yang memang mensimulasikan disbursement.

## 15. Completion criteria tambahan

Perubahan mobile dianggap selesai jika:

- Label tipe reward konsisten pada kartu, detail, riwayat, notifikasi, dan struk.
- Voucher digital tidak menawarkan scan QR pengambilan fisik.
- Saldo simulasi tidak disebut sebagai uang yang sudah dikirim ke DANA, GoPay, atau bank.
- Double tap pada klaim reward, konversi saldo, streak, dan konfirmasi QR tidak menggandakan transaksi.
- `flutter analyze` dan build target yang relevan berhasil.
