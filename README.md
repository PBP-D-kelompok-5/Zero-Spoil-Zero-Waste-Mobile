# 🧟‍♂️ Pantry Necromancer Mobile

> Aplikasi mobile Flutter dari situs web **Pantry Necromancer** untuk Proyek Akhir Semester
> Pemrograman Berbasis Platform (CSGE602022), Fakultas Ilmu Komputer, Universitas Indonesia,
> Semester Gasal 2026/2027. Kelas PBP D, Kelompok 5.

## 🔗 Tautan

| | |
|---|---|
| Unduh APK (GitHub Release) | https://github.com/PBP-D-kelompok-5/Zero-Spoil-Zero-Waste-Mobile/releases/latest |
| Desain aplikasi mobile (Figma) | https://www.figma.com/design/CSdxa6zQOO9W5WI4mnlaJF/Pantry-Necromancer-%E2%80%94-Design-System-and-Mobile-Design?node-id=73-456 |
| Design system situs (Figma, acuan tema) | https://www.figma.com/design/CSdxa6zQOO9W5WI4mnlaJF/Pantry-Necromancer-%E2%80%94-Design-System-and-Mobile-Design |
| Video Promosi Aplikasi | https://drive.google.com/file/d/1ev-TlVALdwJhTnEA5PDqeKm7cCZD9uo3/view?usp=sharing |
| Situs web (PWS) | https://michael-evan51-pantry-necromancer.pws.cs.ui.ac.id/ |
| Repositori situs web Django + API DRF | https://github.com/PBP-D-kelompok-5/Zero-Spoil-Zero-Waste |

## 👥 Anggota Kelompok dan Pembagian Modul

| Nama | NPM | Modul | Folder Flutter | App Django |
|---|---|---|---|---|
| Michael Evan Putra Nugroho | 2506616674 | Modul 1: Pantry Death Clock | `lib/modules/death_clock/` | `death_clock` |
| Nuno Mikael Nugroho | 2506624865 | Modul 2: Recipe Alchemist | `lib/modules/recipe_alchemist/` | `recipe_alchemist` |
| Joshua Carnsyn Suyanto Sidik | 2506593821 | Modul 3: The Dead Drop | `lib/modules/dead_drop/` | `dead_drop` |
| Adam Wahyu Syaputra | 2506534964 | Modul 4: The Graveyard & Waste Analytics | `lib/modules/graveyard/` | `graveyard` |
| Muhammad Syarifudin | 2506657112 | Modul 5: Preservation Grimoire & Smell Test | `lib/modules/grimoire/` | `preservation_grimoire` |

Setiap anggota membangun endpoint DRF modulnya di repo Django, lalu halaman Flutter yang
memakai endpoint itu di folder modulnya sendiri di repo ini. Kerangka bersama (tema, klien HTTP,
login, navigasi, dan README) dikerjakan oleh Michael Evan.

## 📖 Deskripsi Aplikasi

Limbah makanan rumah tangga menyumbang porsi besar sampah makanan dunia. Mahasiswa dan perantau
di kost termasuk kelompok yang rentan: belanja tidak terencana, jadwal padat, dan bahan di kulkas
bersama sering membusuk tanpa disadari.

**Pantry Necromancer** membantu menyelamatkan bahan makanan sebelum terbuang, lewat pemantauan
masa kedaluwarsa ("Death Clock"), resep dari sisa bahan, berbagi surplus dengan tetangga kost,
pencatatan limbah, dan panduan pengawetan. Aplikasi mobile ini memakai data dan akun yang
**sama persis** dengan situs web, jadi perubahan di aplikasi langsung terlihat di situs dan sebaliknya.

## 🧩 Modul

| Modul | Fungsi di aplikasi |
|---|---|
| **Pantry Death Clock** | Inventaris bahan pribadi dengan status Stable, Critical, dan Flatlining serta hitung mundur kedaluwarsa. |
| **Recipe Alchemist** | Koleksi resep pribadi, resep komunitas, dan pencarian resep dari bahan lewat Spoonacular. |
| **The Dead Drop** | Papan berbagi surplus bahan dengan status available, reserved, dan claimed, lengkap dengan lokasi. |
| **The Graveyard & Waste Analytics** | Pencatatan bahan yang terbuang dengan estimasi berat, kerugian rupiah, dan jejak karbon. |
| **Preservation Grimoire & Smell Test** | Wiki teknik pengawetan dan indikator bau, tekstur, serta visual bahan yang tidak layak. |

## 🎭 Peran Pengguna

- **Tamu (belum login):** membaca konten publik, yaitu panduan Grimoire, resep komunitas, dan
  listing Dead Drop. Modul privat menampilkan ajakan untuk masuk.
- **Pengguna terdaftar:** mengelola inventaris, resep, listing, dan catatan limbah miliknya sendiri,
  memesan (reserve) dan mengambil (claim) listing pengguna lain, serta memberi upvote panduan.
  Akunnya sama dengan akun situs web.

## 🔄 Alur Integrasi Data dengan Situs Web (PWS)

```
Aplikasi Flutter ──HTTP/JSON──▶ Django REST Framework (/api/...) ──▶ Model Django ──▶ Database PWS
       ▲                                                                                  │
       └───────────────────────────── JSON ◀──────────────────────────────────────────────┘
```

1. Pengguna login lewat `POST /api/auth/login/`. Django membuat **session** yang sama dengan login
   di situs web. `ApiClient` menyimpan cookie `sessionid` dan token CSRF dari respons.
2. Setiap halaman modul memanggil endpoint DRF modulnya secara asinkron
   (`await context.read<ApiClient>().get('/api/<modul>/...')`), dengan cookie session terlampir.
3. Di Django, **serializer** DRF memvalidasi input dan mengubah data model menjadi JSON. Data privat
   difilter berdasarkan pengguna yang login, jadi data milik orang lain dibalas 404 atau 403.
4. Flutter mem-parsing JSON ke **model Dart** (`fromJson`) lalu menampilkannya dengan widget.
5. Request yang mengubah data (POST/PUT/PATCH/DELETE) membawa header `X-CSRFToken` dan `Origin`,
   sesuai syarat `SessionAuthentication` DRF. `ApiClient` menambahkannya otomatis.
6. Karena aplikasi dan situs memakai database yang sama di PWS, data yang diubah di aplikasi
   langsung muncul di situs web, dan sebaliknya.

Panduan lengkap API ada di
[`docs/API_MOBILE.md`](https://github.com/PBP-D-kelompok-5/Zero-Spoil-Zero-Waste/blob/main/docs/API_MOBILE.md)
di repo Django.

### Endpoint Django REST Framework

Base URL: `https://michael-evan51-pantry-necromancer.pws.cs.ui.ac.id`

| Modul | Endpoint | Fungsi |
|---|---|---|
| Auth | `POST /api/auth/login/` | Login, membuat session |
| Auth | `POST /api/auth/register/` | Daftar akun |
| Auth | `POST /api/auth/logout/` | Logout |
| Auth | `GET /api/auth/me/` | Status login saat ini |
| Auth | `GET /api/auth/csrf/` | Token CSRF untuk request tulis |
| Death Clock | `GET/POST /api/death-clock/items/`, `GET/PUT/PATCH/DELETE /api/death-clock/items/{id}/`, `POST .../items/{id}/resurrect/`, `.../revive/`, `.../quantity/`, `GET /api/death-clock/summary/`, `POST /api/death-clock/demo-data/` | Inventaris bahan pribadi: daftar, detail, tambah, ubah, hapus, tandai sudah diolah, ubah jumlah, ringkasan status, data contoh |
| Recipe Alchemist | `GET/POST /api/recipes/?scope=mine\|community`, `GET/PUT/PATCH/DELETE /api/recipes/{id}/`, `GET /api/recipes/search/`, `POST /api/recipes/save/` | Resep pribadi dan komunitas: daftar, detail, tulis, ubah, hapus; cari resep dari bahan lewat Spoonacular; simpan hasil pencarian ke koleksi |
| Dead Drop | `GET/POST /api/dead-drop/listings/?status=`, `GET/PUT/PATCH/DELETE /api/dead-drop/listings/{id}/`, `POST .../listings/{id}/reserve/`, `.../cancel/`, `.../claim/`, `GET /api/dead-drop/geocode/?q=` | Papan berbagi surplus: daftar, detail, bagikan, ubah, hapus (pemilik); reservasi, batalkan reservasi, tandai sudah diambil; cari koordinat lokasi lewat OpenStreetMap |
| Graveyard | `GET/POST /api/graveyard/items/?category=&reason=&q=&date_from=&date_to=`, `GET/PUT/PATCH/DELETE /api/graveyard/items/{id}/`, `GET /api/graveyard/analytics/`, `POST /api/graveyard/move/{pantry_item_id}/` | Catatan limbah pribadi: daftar dengan filter, detail, catat, ubah, hapus; ringkasan kerugian dan Haunting Wrapped; kuburkan bahan dari Death Clock |
| Grimoire | `GET/POST /api/grimoire/guides/?q=&category=&method=`, `GET/PUT/PATCH/DELETE /api/grimoire/guides/{id}/`, `POST /api/grimoire/guides/{id}/upvote/` | Panduan pengawetan: daftar dengan filter, detail, tulis, ubah, hapus (penulis); upvote dan batalkan upvote |

Endpoint Death Clock, Graveyard, dan semua request tulis wajib login. Ubah dan hapus hanya boleh
oleh pemilik data; pengguna lain dibalas 403 atau 404.

#### Recipe Alchemist di aplikasi

Modul ini punya tiga tab (`lib/modules/recipe_alchemist/`):

| Tab | Isi | Tamu |
|---|---|---|
| **Cari** | Cari resep dari bahan, dengan filter waktu masak dan diet. Hasilnya resep Spoonacular dan resep yang cocok di koleksi atau komunitas. Bisa ikut memakai bahan aktif dari Death Clock | boleh mencari; menyimpan resep meminta masuk |
| **Koleksi Saya** | Resep milik sendiri: tulis, ubah, hapus, catatan pribadi, dan atur apakah dibagikan ke komunitas | diminta masuk |
| **Komunitas** | Resep yang dibagikan pengguna lain | boleh membaca |

Alur pencarian:

1. Flutter memanggil `GET /api/recipes/search/` dengan bahan dan filter sebagai query.
2. Django meminta data ke **Spoonacular** dan mencari di database resep (milik sendiri dan publik).
   API key Spoonacular hanya ada di server, tidak pernah ada di APK.
3. Django membalas satu objek JSON: `results` (Spoonacular), `local_results`, `error`, dan `saved_ids`.
   Bila Spoonacular gagal (mis. kuota habis), `error` berisi pesannya dan `local_results` tetap tampil.
4. Menekan **Simpan** mengirim `POST /api/recipes/save/`. Resep itu masuk ke tabel yang sama dengan
   situs web, jadi langsung muncul di Koleksi Saya pada aplikasi dan situs.

Contoh isi lengkap tiap endpoint ada di bagian "Endpoint Recipe Alchemist" pada
[`docs/API_MOBILE.md`](https://github.com/PBP-D-kelompok-5/Zero-Spoil-Zero-Waste/blob/main/docs/API_MOBILE.md).
Tes modul: `flutter test test/modules/recipe_alchemist/`.

## 🗂️ Struktur Proyek

```
lib/
├── main.dart                  # Provider ApiClient, tema, cek session saat start
├── core/
│   ├── api_client.dart        # Klien HTTP bersama: session, CSRF, error JSON
│   └── config.dart            # BASE_URL server
├── theme/app_theme.dart       # Tema Almanak Grimoire (Malam/Siang), selaras dengan situs
├── models/app_user.dart
├── screens/                   # Login, daftar, kerangka navigasi, beranda, akun
├── widgets/                   # Drawer, logo + nama aplikasi (BrandLockup), placeholder modul, ajakan login
└── modules/
    ├── module_registry.dart   # Daftar modul untuk drawer dan beranda
    ├── death_clock/           # Michael Evan
    ├── recipe_alchemist/      # Nuno
    ├── dead_drop/             # Joshua
    ├── graveyard/             # Adam
    └── grimoire/              # Syarif
```

Logo aplikasi ada di `assets/branding/` (logo, ikon 1024 px, dan logo + nama untuk tema Malam/Siang).
Ikon launcher Android dan splash ada di `android/app/src/main/res/` (`mipmap-*`, `mipmap-anydpi-v26`, `launch_background.xml`).

Navigasi: **bottom navigation** untuk Beranda dan Akun, **drawer** untuk kelima modul.

### Panduan untuk anggota

1. Kerjakan hanya di `lib/modules/<modulmu>/`: halaman di `<modul>_screen.dart`,
   model Dart di `models/`, widget tambahan di `widgets/`. Contoh modul yang sudah jadi:
   `lib/modules/death_clock/` (model, service, halaman daftar dengan filter, dan tesnya di
   `test/modules/death_clock/`).
2. Ambil data dengan klien bersama:

   ```dart
   final api = context.read<ApiClient>();
   final data = await api.get('/api/grimoire/guides/', query: {'q': keyword});
   final guides = (data as List).map((item) => Guide.fromJson(item)).toList();
   ```

   Error dari server dilempar sebagai `ApiException` (`message`, `fieldError('nama_field')`).
3. Warna aksen modul ada di `PnPalette.of(context)` (`ecto`, `ember`, `blood`, `hex`, `frost`).
4. Commit dari akun GitHub masing-masing.

## ▶️ Menjalankan Aplikasi

```bash
flutter pub get
flutter run                                              # memakai server PWS
flutter run --dart-define=BASE_URL=http://10.0.2.2:8000  # Django lokal dari emulator Android
flutter run -d chrome --web-port 5000 --dart-define=BASE_URL=http://localhost:8000  # Flutter web
flutter test
```

Untuk Flutter web, port **5000** wajib dipakai karena hanya origin itu yang diizinkan CORS di Django.

### 📦 Instal APK

1. Buka [halaman Release terbaru](https://github.com/PBP-D-kelompok-5/Zero-Spoil-Zero-Waste-Mobile/releases/latest)
   dan unduh `app-release.apk`.
2. Buka file tersebut di HP Android, lalu izinkan instalasi dari sumber ini bila diminta.
3. Aplikasi langsung memakai server PWS, jadi masuk dengan akun yang sama seperti di situs web.

Membuat APK sendiri: `flutter build apk --release`, hasilnya ada di
`build/app/outputs/flutter-apk/app-release.apk`.

## AI DISCLOSURE

### Modul 3: The Dead Drop

### Alat yang Digunakan
- **Google Antigravity** digunakan untuk backend Django DRF (`dead_drop/`) dan aplikasi mobile Flutter (`lib/modules/dead_drop/`, `test/modules/dead_drop/`).
- Perubahan diverifikasi menggunakan standar `python manage.py test dead_drop`, `flutter analyze`, `flutter test` serta testing manual *end-to-end* di Chrome (`localhost:5000` dengan server Django lokal `localhost:8000` dan pws).

### Strategi Prompt
1. **Pengembangan bertahap berbasis fase (Fase 1–7):** Pengembangan fitur antara modul web dan mobile The Dead Drop dipecah menjadi 7 fase berurutan (klaim & metadata detail, buat listing, ubah & hapus, geocoding Nominatim, peta OpenStreetMap `flutter_map`, ringkasan jumlah status & perpindahan tab otomatis, serta desain ulang UI/UX).
2. **Konfirmasi rencana dan purwarupa sebelum implementasi:** AI diminta membuat daftar perubahan yang direncanakan dan mengonfirmasi batasan cakupan sebelum menulis kode. Untuk pengerjaan UI/UX Fase 7, purwarupa desain HTML interaktif dibuat dan ditinjau secara iteratif terlebih dahulu (misalnya menambahkan warna pada header bagian 1–3 di formulir sambil mempertahankan tombol `Batal` tetap netral) sebelum diimplementasikan ke Flutter.
3. **Batasan cakupan ketat & kendali:** AI dibatasi hanya pada berkas kode modul The Dead Drop (tidak menyentuh modul anggota tim lain, berkas dokumentasi `.md`, serta seluruh operasi tulis Git). Setiap perintah `git add`, pemisahan *Conventional Commit*, *merge*, dan *push* ditinjau serta dijalankan secara manual oleh pengembang.
4. **Audit kode *read-only* & tinjauan konflik *merge* terstruktur:** Setelah implementasi, AI ditugaskan membaca ulang seluruh kode Dead Drop web dan mobile secara *read-only* untuk menyusun daftar bug/risiko berdasarkan prioritas serta daftar rekomendasi. Saat melakukan *merge* dengan `origin/main`, tabel perbandingan konflik berdampingan beserta rekomendasi adopsi dibuat terlebih dahulu sebelum konflik diselesaikan.

### Tujuan
- Mengimplementasikan endpoint Django REST Framework dan layar/widget Flutter untuk mencapai paritas fitur penuh dengan modul web The Dead Drop (CRUD, alur *reserve*/*cancel*/*claim*, geocoding Nominatim, penanda/popup OpenStreetMap, dan ringkasan jumlah status).
- Merancang dan menyempurnakan UI/UX mobile agar selaras dengan tema bersama **Almanak & Grimoire** (mode Malam/Siang) serta terintegrasi rapi dengan kerangka `PnScaffold` dari `origin/main`.
- Menulis dan memelihara pengujian API Django serta pengujian unit/widget Flutter, mendiagnosis kendala *build*/*test*, mengaudit potensi bug *edge-case* dan risiko konkurensi, serta menyusun alur commit Git yang rapi.