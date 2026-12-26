# MiraiNime

Aplikasi streaming anime modern bertema *dark-purple* dengan arsitektur terpisah (*decoupled*): **Node.js Serverless API** di Vercel, **Flutter** untuk aplikasi mobile (Android APK & siap iOS), serta **Supabase** untuk autentikasi dan sinkronisasi data pengguna.

---

## Fitur Utama

- **Auth Gate & Supabase Auth**: Layar awal dengan tombol **Login** & **Daftar**, mendukung **Email + Password** (termasuk lupa password) dan **Google OAuth**.
- **Home**: Hero banner (*Watch Now*), *Update Terbaru*, *Hot*, *Populer*, *Rilis Baru*, dan *Rekomendasi Acak*.
- **Search & Filter**: Pencarian judul serta filter berdasarkan **Genre** dan **Tipe** (`SERIES`, `MOVIE`, `ONA`, `OVA`, `SPECIAL`).
- **Schedule**: Jadwal tayang harian (`SENIN` – `MINGGU`).
- **Detail Anime**: Sinopsis, metadata, toggle *Favorite* & *Watchlist*, dan daftar episode.
- **Video Player**: Pemutaran MP4 hingga **360p – 1080p**, kontrol seek ±10 detik, kecepatan putar (`0.75x` – `2.0x`), dan *Resume Watching*.
- **Library**: *Watchlist*, *History*, dan *Favorite* tersinkronisasi ke cloud Supabase.
- **3-Layer Caching**: Disk cache (`shared_preferences`) di Flutter, Vercel CDN Edge Cache (`s-maxage` + `stale-while-revalidate`), dan `api_tokens` cache di Supabase.

---

## Struktur Repository

```text
mirainime/
├── backend/                          # Node.js ES Modules API (Vercel Serverless)
│   ├── api/index.js                  # Entry point Vercel
│   ├── src/
│   │   ├── clients/animein.js        # HTTP/2 API client
│   │   ├── config/env.js             # Environment config
│   │   ├── middlewares/
│   │   │   ├── cache.js              # CDN Cache-Control & noStore
│   │   │   └── errorHandler.js       # Standard JSON error handler
│   │   ├── services/
│   │   │   ├── tokenStore.js         # Supabase api_tokens store
│   │   │   └── authService.js        # Guest & service token lifecycle
│   │   ├── routes/
│   │   │   ├── home.js               # /home, /popular, /hot, /new, /random, /latest
│   │   │   ├── explore.js            # /search, /explore, /schedule, /genres, /years
│   │   │   ├── anime.js              # /movie/:id, /episodes/:id, /stream/:episodeId
│   │   │   └── system.js             # /health
│   │   └── app.js
│   ├── vercel.json
│   ├── package.json
│   └── .env.example
├── mobile/                           # Flutter App (Android & iOS)
│   ├── lib/
│   │   ├── core/
│   │   │   ├── config/app_config.dart
│   │   │   ├── theme/app_theme.dart
│   │   │   ├── cache/cache_service.dart
│   │   │   ├── network/api_client.dart
│   │   │   └── services/
│   │   │       ├── anime_repository.dart
│   │   │       └── user_library_service.dart
│   │   ├── features/
│   │   │   ├── splash/splash_page.dart
│   │   │   ├── auth/                 # welcome, login, register, forgot_password, auth_controller
│   │   │   ├── shell/main_shell.dart # 4 tab utama (Home, Search, Library, Profile)
│   │   │   ├── home/home_page.dart
│   │   │   ├── search/search_page.dart
│   │   │   ├── schedule/schedule_page.dart
│   │   │   ├── detail/detail_page.dart
│   │   │   ├── player/player_page.dart
│   │   │   └── library/library_page.dart
│   │   ├── shared/widgets/
│   │   │   ├── anime_card.dart
│   │   │   └── primary_button.dart
│   │   └── main.dart
│   ├── pubspec.yaml
│   └── .env.example
├── supabase/
│   └── schema.sql                    # Tables, indexes, triggers, & RLS policies
└── .github/
    └── workflows/
        └── build-apk.yml             # Auto-build & release APK
