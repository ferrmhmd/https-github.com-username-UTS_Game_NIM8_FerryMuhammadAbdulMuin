# UTS Pemrograman Game (IN-47347) - Godot 4

- **Nama:** Ferry Muhammad Abdul Mu'in
- **NIM:** [Isi NIM Lengkap Anda] (Digit terakhir: 8)
- **Varian Tugas:** Bintang — Kekuatan lompat naik 30% selama 5 detik & ProgressBar sisa durasi efek

## Kontrol Permainan
- **W / A / S / D** atau **Tombol Panah**: Menggerakkan karakter mengikuti arah sudut pandang kamera
- **Spasi (Space)**: Melompat (kekuatan lompat naik 30% selama 5 detik setelah mengambil Bintang, memungkinkan naik ke platform marmer tinggi; Bintang akan muncul kembali 10 detik setelah diambil)
- **Mouse / Scroll Wheel**: Mengarahkan sudut kamera secara bebas 360° & zoom jarak kamera (kamera juga otomatis mengikuti arah gerak karakter secara lembut)
- **M**, **Tab**, atau **ESC**: Membuka / menutup menu Settings (atur volume slider bus `SFX`)

## Daftar Script (`.gd`) yang Ditambahkan / Diubah
1. `player.gd` — Mengatur pergerakan karakter 3D berbasis arah kamera, kamera orbit fleksibel dengan `SpringArm3D` anti-tembus dinding dan *auto-follow* arah gerak, reload scene otomatis saat karakter terjatuh keluar arena (`fall_threshold_y = -4.0`), enkapsulasi variabel status (`_current_jump_velocity`, `_boost_duration`, `_boost_time_left`, `_is_boost_active`), efek peningkatan lompatan 30% selama 5 detik melalui fungsi `activate_jump_boost()`, serta sinyal `jump_boost_updated` dan `jump_boost_ended`.
2. `collectible_base.gd` — Kelas induk (`CollectibleBase`) untuk penerapan konsep inheritance dan signal pada objek collectible.
3. `star.gd` — Script reusable (`CollectibleStar`) untuk scene `star.tscn` yang mendeteksi kolisi dengan Player melalui `Area3D`, memicu efek lompat +30%, memutar efek suara pada bus `"SFX"`, menyembunyikan objek saat diambil, dan memunculkannya kembali setelah 10 detik (`respawn_delay = 10.0`).
4. `hud.gd` — Mengatur tampilan responsif `ProgressBar` sisa durasi efek berdasarkan sinyal dari `Player` serta mengelola slider volume bus `"SFX"` pada panel Settings.
5. `world.gd` — Menghubungkan sinyal dari `Player` ke `HUD` secara decoupled pada scene utama `world.tscn`.
