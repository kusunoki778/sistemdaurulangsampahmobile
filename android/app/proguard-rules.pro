# Aturan ProGuard/R8 untuk Livora.
# Tujuan: memperkecil APK tanpa merusak plugin Flutter, Firebase, dan Google Sign-In.

# Flutter engine dan embedding dimuat lewat refleksi.
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.**

# Firebase / Google Play Services memakai refleksi untuk inisialisasi.
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# Annotation yang dibutuhkan Firebase saat runtime.
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes EnclosingMethod

# Model yang di-serialize (mis. data FCM) harus tetap punya nama field.
-keepclassmembers class * {
    @com.google.firebase.database.PropertyName <fields>;
}

# Hindari peringatan library opsional yang tidak dipakai.
-dontwarn org.jetbrains.annotations.**
-dontwarn javax.annotation.**
