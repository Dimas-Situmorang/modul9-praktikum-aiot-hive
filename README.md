# PPBL Modul 9 Praktikum AIoT

Praktikum: Riwayat sensor bencana menggunakan Hive dan ambang siaga menggunakan SharedPreferences.

Mahasiswa: Dimas Setiawan Situmorang  
NIM: 707012400086  
Kelas: SIKC 48-03  
Mata kuliah: Pemrograman Perangkat Bergerak Lanjut

## Fitur

- Menyimpan pembacaan sensor pada `pembacaanSensorBox` dengan key ID unik.
- Membaca riwayat sensor terurut dari waktu terbaru.
- Mengoreksi dan menghapus satu pembacaan.
- Mengatur ambang Waspada dan Siaga per jenis sensor melalui SharedPreferences.
- Menampilkan status Aman, Waspada, atau Siaga dari pembacaan terbaru.
- Data tersedia offline dan tetap tersimpan setelah aplikasi dimulai ulang.

## Menjalankan

```bash
flutter pub get
flutter run
```

## Pengumpulan

- Laporan gabungan Modul 9: [PDF](output/pdf/Modul9_707012400086_Dimas_Setiawan_Situmorang.pdf)
- Repo Tugas Akhir IKAPI Jawa Barat: https://github.com/Dimas-Situmorang/modul9-tubes-ikapi-jabar
