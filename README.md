# PIDZX Ultimate Game Companion

## Struktur
- `lib/main.dart`: aplikasi Flutter dan animasi UI.
- `android/app/src/main/AndroidManifest.xml`: izin visibilitas package untuk Free Fire dan Free Fire MAX.
- `android/app/src/main/kotlin/id/pidzx/pidzx/MainActivity.kt`: deteksi, peluncuran game, info RAM/baterai/suhu melalui Android.
- `.github/workflows/build.yml`: build APK otomatis lewat GitHub Actions.

## Build APK dari HP
1. Upload isi folder project ini ke root repository GitHub (bukan folder PIDZX_Ultimate bersarang).
2. Pastikan branch bernama `main` atau `master`.
3. Buka tab Actions dan jalankan workflow `Build PIDZX APK`.
4. Jika berhasil, unduh artifact `PIDZX-Ultimate-APK`, ekstrak ZIP, lalu instal `app-release.apk`.

## Fitur aktif
1. Deteksi Free Fire.
2. Deteksi Free Fire MAX.
3. Status terpasang/belum.
4. Peluncuran Free Fire.
5. Peluncuran Free Fire MAX.
6. Buka halaman info aplikasi game.
7. Scan ulang game.
8. Info model perangkat.
9. Info versi Android.
10. Monitor RAM tersedia/total.
11. Monitor level baterai.
12. Pembacaan suhu baterai (jika perangkat menyediakan).
13. Tes latency HTTP ke endpoint Google (bukan ping server game).
14. Latihan refleks 30 detik.
15. Hitungan target kena.
16. Hitungan tap dan akurasi latihan.
17. Sensitivity Lab berupa slider/catatan lokal.
18. Panduan baterai dan suhu.
19. Panduan pembersihan aman.
20. Panduan Focus Mode.
21. Panduan keamanan.
22. Link dukungan Free Fire.
23. Refresh informasi perangkat.

Catatan: aplikasi Android biasa tidak dapat mengubah sensitivitas internal Free Fire, memaksa FPS, menghapus cache game lain, atau menjamin kenaikan performa. Fitur yang disebut panduan memang membuka informasi/panduan, bukan mengubah sistem secara otomatis.
