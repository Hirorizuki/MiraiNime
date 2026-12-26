# MiraiNime

Aplikasi streaming anime modern bertema *dark-purple* dengan arsitektur terpisah (*decoupled*): **Node.js Serverless API** di Vercel, **Flutter** untuk aplikasi mobile (Android & siap iOS), serta **Supabase** untuk autentikasi dan sinkronisasi data pengguna.

---

## Fitur Utama

### Katalog & Eksplorasi
- **Home**: Hero banner (*Watch Now*), daftar *Popular*, *Hot*, *New Release*, *Random*, dan *Latest Episodes*.
- **Search & Filter**: Pencarian judul serta filter berdasarkan **Genre**, **Tahun**, **Studio**, **Tipe** (`SERIES`, `ONA`, `SPECIAL`, `OVA`, `MOVIE`), dan urutan (`views`, `alphabet`).
- **Schedule**: Jadwal tayang anime harian (`SENIN` – `MINGGU`).
- **Detail Anime**: Sinopsis, metadata, poster/backdrop, dan daftar episode dengan paginasi.
- **Video Player**: Pemutaran video hingga **360p – 1080p** (MP4), kontrol seek ±10 detik, kecepatan putar, dan *Resume Watching*.

### Akun & Library Pengguna
- **Auth Gate**: Layar awal dengan pilihan **Login** dan **Daftar**.
- **Supabase Auth**: Mendukung **Email + Password** (lengkap dengan daftar & lupa password) serta **Google OAuth**.
- **Library**: *Watchlist*, *Favorites*, dan *Watch History* yang tersinkronisasi ke cloud.
- **Settings**: Preferensi kualitas video default, auto-next episode, dan data saver.

### Performa & Efisiensi
- **3-Layer Caching**:
  1. *Client-side cache* (disk & image cache) di aplikasi Flutter untuk meminimalkan request saat buka-tutup aplikasi.
  2. *Edge CDN cache* di Vercel (`Cache-Control: s-maxage` & `stale-while-revalidate`) untuk endpoint katalog publik.
  3. *Shared token cache* di Supabase (`api_tokens`) agar serverless function tidak terus-menerus meminta token baru saat *cold start*.

---

## Arsitektur & Tech Stack

- **Mobile App (`/mobile`)**: Flutter (Dart) — build APK otomatis via GitHub Actions.
- **Backend API (`/backend`)**: Node.js 20+ (ES Modules) — di-deploy sebagai Vercel Serverless Functions.
- **Auth & Database (`/supabase`)**: Supabase (PostgreSQL, Row Level Security, Google OAuth, Triggers).
- **CI/CD (`/.github/workflows`)**: GitHub Actions untuk build rilis APK.

---

## Struktur Repository

```text
mirainime/
├── backend/                  # Node.js API (Vercel Serverless)
│   ├── api/
│   │   └── index.js          # Entry point Vercel
│   ├── src/
│   │   ├── clients/          # HTTP/2 API client
│   │   ├── config/           # Konfigurasi & validasi env
│   │   ├── middlewares/      # Cache headers, error handler, rate limit
│   │   ├── services/         # Token store (Supabase) & normalisasi katalog
│   │   ├── routes/           # Home, Explore, Anime, System routes
│   │   └── app.js
│   ├── vercel.json
│   ├── package.json
│   └── .env.example
├── mobile/                   # Flutter App (Android & iOS)
│   ├── lib/
│   │   ├── core/             # Config, network, local cache, theme, router
│   │   ├── features/         # Splash, Auth, Home, Search, Detail, Player, Library, Schedule, Profile
│   │   ├── shared/           # Reusable UI components
│   │   └── main.dart
│   ├── pubspec.yaml
│   └── .env.example
├── supabase/
│   └── schema.sql            # Schema tabel, trigger, & RLS policies
└── .github/
    └── workflows/
        └── build-apk.yml     # Build APK otomatis
