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

## 🧱 Implementasi per Modul

Setiap modul memenuhi empat poin per anggota di soal: widget layout dan input, event handling,
pemanggilan asinkron ke web service Django, serta pengolahan JSON menjadi model Dart.

| Modul | Halaman | Widget & event handling utama | Pemanggilan API & JSON |
|---|---|---|---|
| **Death Clock** | Daftar, detail, form tambah/ubah | Ubin status yang bisa diketuk untuk memfilter, panel filter (cari, status, kategori, tempat simpan), stepper jumlah dengan *optimistic update*, tombol Sudah diolah / Kembalikan, Ke Graveyard, dialog hapus, form dengan dropdown, date picker, dan switch perkiraan kedaluwarsa otomatis | `DeathClockService` → `/api/death-clock/` (daftar, ringkasan, tambah, ubah, hapus, jumlah, resurrect/revive, data contoh); JSON → `PantryItem`, `PantrySummary`; error per field dari server ditampilkan di form |
| **Recipe Alchemist** | Tab Cari / Koleksi saya / Komunitas, detail, form tulis/ubah | Form pencarian bahan dengan switch "pakai bahan Death Clock", filter waktu masak dan diet, tombol Simpan pada hasil Spoonacular, form resep dengan validasi | `RecipeAlchemistService` → `/api/recipes/`, `search/`, `save/`; JSON → `Recipe`, `RecipeSearchResult` (hasil Spoonacular + hasil lokal + pesan error kuota) |
| **The Dead Drop** | Daftar per status + peta, detail, form bagikan | Peta OpenStreetMap (`flutter_map`), kartu ringkasan status, tombol Reservasi / Batalkan / Tandai diklaim, form dengan pencarian koordinat, lokasi GPS saat ini (`geolocator`), dan pemilih tanggal-waktu | `DeadDropService` → `/api/dead-drop/listings/`, `reserve/`, `cancel/`, `claim/`, `geocode/`; JSON → `FoodListing`, `GeocodeResult` |
| **The Graveyard** | Daftar nisan + analitik, detail, form catat, kuburkan dari Death Clock, pemindai barcode | Pencarian *debounced*, filter kategori/alasan/rentang tanggal, carousel Haunting Wrapped, pemindai barcode (`mobile_scanner`) yang mengisi form dari OpenFoodFacts, hapus massal lewat mode pilih, dialog Grim Reaper (goyangkan HP lewat `sensors_plus` atau tekan-tahan) | `GraveyardService` + `GraveyardController` (Provider) → `/api/graveyard/items/`, `analytics/`, `move/{id}/`; JSON → `GraveyardItem`, `GraveyardAnalytics` |
| **Preservation Grimoire** | Daftar, detail, form tulis/ubah | Pencarian, chip kategori, tombol Upvote (nyala/mati), Ubah, dialog Hapus, form dengan dropdown kategori dan validasi | `/api/grimoire/guides/`, `{id}/`, `{id}/upvote/`; JSON → `Guide` |

Kerangka bersama (`lib/core/api_client.dart`) menyimpan cookie session dan token CSRF setelah login,
menambahkan header `X-CSRFToken` dan `Origin` pada request tulis, lalu mengubah error Django
(`{"detail": ...}` atau error per field) menjadi `ApiException` yang ditampilkan di layar.

## 🧰 Teknologi

| Paket | Kegunaan |
|---|---|
| `provider` | Membagikan `ApiClient` dan state modul ke seluruh widget |
| `http` | Request ke web service Django REST Framework |
| `shared_preferences` | Menyimpan pilihan tema Malam/Siang |
| `flutter_map`, `latlong2` | Peta OpenStreetMap di Dead Drop |
| `geolocator` | Lokasi GPS saat membuat listing Dead Drop |
| `mobile_scanner` | Pemindai barcode produk di Graveyard |
| `sensors_plus` | Gerakan goyang untuk konfirmasi hapus di Graveyard |

Font Grenze Gotisch, Atkinson Hyperlegible Next, dan Space Mono dibundel di `assets/fonts/`
(lisensi OFL), sama dengan situs web.

## ✅ Testing

```bash
flutter test                          # semua tes
flutter test test/modules/death_clock # tes satu modul
```

Tes unit dan widget ada di `test/`, satu folder per modul. Tes tidak menghubungi PWS: setiap modul
memakai **server palsu** berbasis `MockClient` dari paket `http` (mis.
`test/modules/death_clock/fake_server.dart`, `test/modules/grimoire/fake_grimoire_server.dart`)
yang meniru endpoint DRF, termasuk validasi, hak akses pemilik, dan error server. Dengan begitu
alur daftar, detail, form, aksi, dan pesan error bisa diuji tanpa internet.

## 🗂️ Struktur Proyek

```
lib/
├── main.dart                  # Provider ApiClient, tema, cek session saat start
├── core/
│   ├── api_client.dart        # Klien HTTP bersama: session, CSRF, error JSON
│   └── config.dart            # BASE_URL server
├── theme/
│   ├── app_theme.dart         # Tema Almanak & Grimoire (Malam/Siang), warna dan font sama dengan situs
│   └── theme_controller.dart  # Pilihan tema Malam/Siang, disimpan dengan shared_preferences
├── models/app_user.dart
├── screens/                   # Beranda, login, daftar, akun & server
├── widgets/
│   ├── pn/                    # Komponen bersama gaya situs: kop + menu ☰ (pn_page), hero, ubin status,
│   │                          # badge, meter, kartu bergaya cetak (print_border), latar halaman
│   ├── brand_lockup.dart      # Logo + nama aplikasi
│   └── login_required.dart    # Ajakan masuk untuk fitur privat
└── modules/
    ├── module_registry.dart   # Daftar lima fitur untuk menu ☰ dan beranda
    ├── death_clock/           # Michael Evan
    ├── recipe_alchemist/      # Nuno
    ├── dead_drop/             # Joshua
    ├── graveyard/             # Adam
    └── grimoire/              # Syarif
```

Logo aplikasi ada di `assets/branding/` (logo, ikon 1024 px, dan logo + nama untuk tema Malam/Siang).
Ikon launcher Android dan splash ada di `android/app/src/main/res/` (`mipmap-*`, `mipmap-anydpi-v26`, `launch_background.xml`).

Navigasi dibuat sama dengan situs: setiap halaman memakai kop berisi logo, tombol tema
**MALAM/SIANG**, dan tombol **☰** yang membuka menu kelima fitur beserta akun (masuk, daftar, keluar).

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

## 🤖 AI Disclosure

Kami menggunakan alat AI selama pengembangan. Setiap anggota bertanggung jawab memahami, menguji,
dan dapat menjelaskan seluruh kode di modulnya, termasuk bagian yang dibuat dengan bantuan AI.
Seluruh operasi Git (commit, merge, push, Release) dilakukan sendiri oleh setiap anggota.
Penggunaan AI pada situs web Django saat Proyek Tengah Semester tercatat di
[README repo Django](https://github.com/PBP-D-kelompok-5/Zero-Spoil-Zero-Waste#-penggunaan-ai).

### Modul 1: Pantry Death Clock & kerangka bersama

#### Alat yang Digunakan
- **Claude** (aplikasi Claude, mode Cowork) digunakan untuk backend Django DRF (`main/api_*`, `death_clock/`), kerangka aplikasi Flutter (`lib/core/`, `lib/theme/`, `lib/widgets/`, `lib/screens/`), modul Death Clock (`lib/modules/death_clock/`, `test/modules/death_clock/`), serta desain Figma mobile, logo, dan README.
- Perubahan diverifikasi dengan `python manage.py test`, `flutter analyze`, `flutter test`, dan uji manual di HP terhadap server PWS.

#### Strategi Prompt
1. **Spesifikasi dan batasan di awal:** setiap tugas diawali spesifikasi fitur, pola yang harus diikuti (alur autentikasi dan tampilan situs web), bahasa (Bahasa Indonesia), dan larangan bagi AI untuk melakukan operasi Git apa pun.
2. **Bukti sebelum diterima:** AI diminta menjalankan tes Django dan menunjukkan hasilnya sebelum perubahan diterapkan. Karena AI tidak dapat menjalankan Flutter SDK di lingkungannya, `flutter analyze` dan `flutter test` dijalankan sendiri, lalu log hasilnya dibaca bersama untuk perbaikan.
3. **Bertahap dan bisa ditinjau:** pekerjaan dipecah per tahap (fondasi DRF dan login, API Death Clock, halaman Flutter, tampilan seperti situs), dan setiap tahap ditulis ke working tree untuk ditinjau sebelum di-commit.
4. **Audit progres tim:** AI diminta membandingkan kondisi repo dan API di PWS dengan ketentuan tugas, lalu menyusun daftar kekurangan beserta prioritasnya.

#### Tujuan
- Membangun fondasi Django REST Framework (autentikasi session + CSRF untuk Flutter) dan `ApiClient` bersama yang dipakai kelima modul.
- Mengimplementasikan endpoint DRF dan halaman Flutter Death Clock (daftar, filter, detail, form, jumlah, sudah diolah, data contoh) beserta tes dengan server palsu.
- Menyelaraskan identitas visual aplikasi dengan situs web (logo, tema Malam/Siang, kop dan menu ☰), membuat desain Figma mobile, serta menulis tes tambahan untuk modul Grimoire dan data contoh publik di PWS.
- Kendala yang ditemui: beberapa tes gagal setelah perubahan tampilan (mis. badge meluber pada font tes) dan diperbaiki; build APK gagal karena NDK tidak terpasang otomatis sehingga NDK dipasang manual.

### Modul 2: Recipe Alchemist

#### Alat yang Digunakan
- **Gemini** digunakan untuk backend Django DRF (`recipe_alchemist/`) dan aplikasi mobile Flutter (`lib/modules/recipe_alchemist/`, `test/modules/recipe_alchemist/`).
- Perubahan diverifikasi dengan `python manage.py test recipe_alchemist`, `flutter test test/modules/recipe_alchemist/`, dan uji manual terhadap server PWS.

#### Strategi Prompt
1. **Bertahap per lapisan:** model Dart (`Recipe`, draft, hasil pencarian) beserta tesnya dikerjakan lebih dulu, lalu service API, kemudian layar (tab Cari, Koleksi Saya, Komunitas, detail, dan form).
2. **Mengikuti kontrak API:** AI diberi bentuk JSON dari endpoint `search/` dan `save/` agar parsing di Flutter sesuai dengan respons Django, termasuk kasus kuota Spoonacular habis.
3. **Tinjau dan uji sendiri:** kode dari AI dipakai sebagai contoh awal, lalu dijelaskan, diuji, dan diperbaiki sebelum di-commit.

#### Tujuan
- Mengimplementasikan endpoint DRF resep (CRUD pemilik, pencarian Spoonacular, simpan hasil pencarian) dan layar Flutter yang setara dengan modul web.
- Menulis tes model, service, dan layar dengan server palsu.

### Modul 3: The Dead Drop

#### Alat yang Digunakan
- **Google Antigravity** digunakan untuk backend Django DRF (`dead_drop/`) dan aplikasi mobile Flutter (`lib/modules/dead_drop/`, `test/modules/dead_drop/`).
- Perubahan diverifikasi menggunakan standar `python manage.py test dead_drop`, `flutter analyze`, `flutter test` serta testing manual *end-to-end* di Chrome (`localhost:5000` dengan server Django lokal `localhost:8000` dan pws).

#### Strategi Prompt
1. **Pengembangan bertahap berbasis fase (Fase 1–7):** Pengembangan fitur antara modul web dan mobile The Dead Drop dipecah menjadi 7 fase berurutan (klaim & metadata detail, buat listing, ubah & hapus, geocoding Nominatim, peta OpenStreetMap `flutter_map`, ringkasan jumlah status & perpindahan tab otomatis, serta desain ulang UI/UX).
2. **Konfirmasi rencana dan purwarupa sebelum implementasi:** AI diminta membuat daftar perubahan yang direncanakan dan mengonfirmasi batasan cakupan sebelum menulis kode. Untuk pengerjaan UI/UX Fase 7, purwarupa desain HTML interaktif dibuat dan ditinjau secara iteratif terlebih dahulu (misalnya menambahkan warna pada header bagian 1–3 di formulir sambil mempertahankan tombol `Batal` tetap netral) sebelum diimplementasikan ke Flutter.
3. **Batasan cakupan ketat & kendali:** AI dibatasi hanya pada berkas kode modul The Dead Drop (tidak menyentuh modul anggota tim lain, berkas dokumentasi `.md`, serta seluruh operasi tulis Git). Setiap perintah `git add`, pemisahan *Conventional Commit*, *merge*, dan *push* ditinjau serta dijalankan secara manual oleh pengembang.
4. **Audit kode *read-only* & tinjauan konflik *merge* terstruktur:** Setelah implementasi, AI ditugaskan membaca ulang seluruh kode Dead Drop web dan mobile secara *read-only* untuk menyusun daftar bug/risiko berdasarkan prioritas serta daftar rekomendasi. Saat melakukan *merge* dengan `origin/main`, tabel perbandingan konflik berdampingan beserta rekomendasi adopsi dibuat terlebih dahulu sebelum konflik diselesaikan.

#### Tujuan
- Mengimplementasikan endpoint Django REST Framework dan layar/widget Flutter untuk mencapai paritas fitur penuh dengan modul web The Dead Drop (CRUD, alur *reserve*/*cancel*/*claim*, geocoding Nominatim, penanda/popup OpenStreetMap, dan ringkasan jumlah status).
- Merancang dan menyempurnakan UI/UX mobile agar selaras dengan tema bersama **Almanak & Grimoire** (mode Malam/Siang) serta terintegrasi rapi dengan kerangka `PnScaffold` dari `origin/main`.
- Menulis dan memelihara pengujian API Django serta pengujian unit/widget Flutter, mendiagnosis kendala *build*/*test*, mengaudit potensi bug *edge-case* dan risiko konkurensi, serta menyusun alur commit Git yang rapi.

### Modul 4: The Graveyard & Waste Analytics

#### Alat yang Digunakan
- **Gemini (Google Antigravity)** dipakai selama pengerjaan API Django REST Framework (`graveyard/` dan dokumentasi di `docs/API_MOBILE.md`) serta implementasi Flutter (`lib/modules/graveyard/`, penambahan tombol pindah ke Graveyard pada Modul 1 di `lib/modules/death_clock/pantry_item_detail_screen.dart`, izin kamera dan getar di `android/app/src/main/AndroidManifest.xml`, serta tes di `test/graveyard_test.dart` dan `test/modules/graveyard/`).
- Hasil perubahan dicek ulang dengan `python manage.py test graveyard`, `flutter analyze`, `flutter test test/graveyard_test.dart test/modules/graveyard/`, ditambah uji coba langsung di HP Android untuk fitur kamera barcode dan sensor goyang/haptik.

#### Strategi Prompt
1. **Mulai dari fondasi data lalu naik ke fitur interaksi:** Pengerjaan dipecah bertahap. Awalnya saya minta kerangka endpoint DRF (daftar dan detail) beserta model dan halaman baca di Flutter dulu, lalu dilanjutkan ke kontrak API lengkap (analitik, pindah item dari Death Clock, *rate limit* request tulis), CRUD dengan `GraveyardController` (*Provider*, *cache*, dan *optimistic delete*), filter pencarian dan *Haunting Wrapped*, sampai fitur sensor.
2. **Menjelaskan alur pengguna dan skenario gagal di awal:** Saat meminta fitur baru, saya menyertakan bentuk data yang diharapkan serta kondisi gagal yang perlu ditangani, misalnya ketika barcode tidak ditemukan di OpenFoodFacts, perilaku *partial rollback* jika hapus massal sebagian gagal, serta opsi tekan-tahan 1,5 detik (`HoldToConfirmButton`) sebagai alternatif goyang 3x untuk perangkat tanpa akselerometer.
3. **Minta tes sekalian dan jadikan acuan perbaikan:** Setiap fitur baru disertai permintaan tes unit dan widget (model, service, controller, `OpenFoodFactsService`, `ReaperDeleteDialog`, hingga alur pindah item dari Death Clock). Saat ada perilaku yang tidak sesuai waktu diuji coba, saya minta penjelasan alur kodenya lalu diperbaiki bersama sebelum lanjut.
4. **Pembatasan ruang lingkup dan kontrol Git manual:** Perubahan difokuskan pada modul Graveyard, ditambah penyesuaian khusus di halaman detail Modul 1 (`pantry_item_detail_screen.dart`) untuk menambahkan tombol pindah item ke Graveyard. Pemecahan commit, pembuatan PR, review perubahan, dan merge tetap saya kerjakan sendiri.

#### Tujuan
- Membangun backend DRF Graveyard (CRUD, agregasi analitik, pemindahan item dari Death Clock, validasi serializer, dan pembatasan request tulis) beserta tampilan Flutter yang mencakup fitur versi web, mulai dari pencarian *debounced*, filter alasan dan rentang tanggal, ringkasan kerugian dan $CO_2e$, carousel *Haunting Wrapped*, hingga tata letak tablet.
- Memanfaatkan fitur perangkat mobile agar pencatatan limbah lebih praktis dan interaktif, yaitu pemindai barcode lewat `mobile_scanner` dengan lookup OpenFoodFacts ber-*cache* lokal, konfirmasi hapus *Grim Reaper* memakai 3x goyang (`sensors_plus`) atau tekan-tahan 1,5 detik dengan efek haptik, serta mode pilih *checklist* untuk hapus massal.
- Menjaga stabilitas kode melalui tes API Django dan tes unit/widget Flutter, sekaligus memperbaiki kendala yang muncul saat uji coba, seperti mengganti `ListView` menjadi `SingleChildScrollView` di `GraveyardFormScreen` agar isian tidak hilang saat form digulir, merapikan posisi tombol aksi pada kartu, serta menyejajarkan tombol *Resurrect* dan tombol ke *Graveyard* di detail Death Clock.

### Modul 5: Preservation Grimoire & Smell Test

#### Alat yang Digunakan
- **Gemini** digunakan untuk backend Django DRF (`preservation_grimoire/`) dan aplikasi mobile Flutter (`lib/modules/grimoire/`).
- Perubahan diverifikasi dengan `python manage.py test preservation_grimoire`, `flutter test`, dan uji manual terhadap server PWS.

#### Strategi Prompt
1. **Bertahap:** endpoint DRF (tulis oleh penulis dan upvote) dikerjakan lebih dulu, lalu model `Guide`, form tambah/ubah, aksi upvote, ubah, dan hapus di halaman detail, kemudian tes.
2. **Penjelasan dan perbaikan galat:** AI diminta menjelaskan alur kode dan arti galat yang muncul, lalu perbaikannya diuji sendiri.

#### Tujuan
- Mengimplementasikan endpoint DRF Grimoire (CRUD oleh penulis, upvote) dan layar Flutter untuk menulis, mengubah, menghapus, dan memberi upvote panduan.
- Kendala yang ditemui: form sempat memiliki galat sintaks dan isi request upvote tidak sesuai dengan API, keduanya diperbaiki sebelum di-merge.
