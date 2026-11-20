# Livora Mobile

Aplikasi member Livora untuk Android, dibangun dengan Flutter.

## Menjalankan

```bash
flutter pub get
flutter run
```

Alamat API diberikan saat menjalankan atau membangun aplikasi:

```bash
flutter run --dart-define=LIVORA_API=http://10.0.2.2:8000/api
```

## Build APK

```bash
flutter build apk --release --target-platform android-arm64 --obfuscate --split-debug-info=build/debug-symbols --dart-define=LIVORA_API=https://alamat-api.example/api
```

APK hasil build dapat disalin ke `dist/`. Berkas `dist/*.apk` tidak masuk repo dan dibagikan terpisah lewat Google Drive:

https://drive.google.com/file/d/1FrLFW4ifPWK6S2_bcisQLk1Ro3HSZihV/view?usp=sharing

## Pengujian

```bash
flutter analyze
flutter test
```

## Struktur penting

- `lib/screens/`: layar aplikasi member
- `lib/core/`: tema, format, API client, dan notifikasi
- `lib/widgets/`: komponen bersama
- `docs/`: audit aplikasi mobile dan panduan pemasangan APK
- `dist/`: tempat menaruh APK hasil build, tidak masuk repo

## Keamanan

Jangan menyimpan API key pihak ketiga di dalam repo. Kunci tanda tangan Android ada di `android/key.properties` dan `*.jks`, keduanya diabaikan Git.
