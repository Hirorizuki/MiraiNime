import https from 'node:https';
import { URL } from 'node:url';

const CONFIG = {
  baseUrl: process.env.ANIMEIN_BASE_URL || 'https://animeinweb.com',
  proxyBase: process.env.ANIMEIN_PROXY_BASE || 'https://animeinweb.com/api/proxy',
  proxySecret: process.env.ANIMEIN_PROXY_SECRET || 'animein-secure-proxy-key-123',
  userAgent:
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
  timeout: 15000,
};

const DAYS = ['MINGGU', 'SENIN', 'SELASA', 'RABU', 'KAMIS', 'JUMAT', 'SABTU'];

export function setTimeoutMs(ms) {
  const n = Number(ms);
  if (Number.isFinite(n) && n > 0) {
    CONFIG.timeout = n;
  }
  return CONFIG.timeout;
}

// Kompatibilitas untuk authService.js lama (scraper baru tidak butuh guest token)
export async function guestInfo() {
  return {
    token: 'proxy-mode',
    guest_token: 'proxy-mode',
    access_token: 'proxy-mode',
    expires_in: 86400,
  };
}

export class AnimeinError extends Error {
  constructor(code, message, status = null, data = null) {
    super(message || code || 'AnimeinError');
    this.name = 'AnimeinError';
    this.code = code || 'ERROR';
    this.status = status;
    this.data = data;
  }
}

function cleanImageUrl(raw) {
  if (!raw || typeof raw !== 'string') return '';
  const trimmed = raw.trim();
  if (!trimmed) return '';
  return trimmed.replace(/^(https?:\/\/)(.*)$/i, (_, proto, rest) => {
    return `${proto}${rest.replace(/\/+/g, '/')}`;
  });
}

function normalizeMovie(item = {}) {
  return {
    ...item,
    image_poster: cleanImageUrl(item.image_poster),
    image_cover: cleanImageUrl(item.image_cover),
  };
}

function request(path, queryParams = {}) {
  return new Promise((resolve, reject) => {
    const target = path.startsWith('http') ? path : `${CONFIG.proxyBase}${path}`;
    const url = new URL(target);

    for (const [k, v] of Object.entries(queryParams)) {
      if (v !== undefined && v !== null && v !== '') {
        url.searchParams.set(k, String(v));
      }
    }

    const options = {
      hostname: url.hostname,
      port: url.port || 443,
      path: `${url.pathname}${url.search}`,
      method: 'GET',
      headers: {
        'User-Agent': CONFIG.userAgent,
        Referer: `${CONFIG.baseUrl}/`,
        'x-proxy-secret': CONFIG.proxySecret,
        Accept: 'application/json, text/plain, */*',
        'Accept-Language': 'id-ID,id;q=0.9,en-US;q=0.8,en;q=0.7',
      },
      timeout: CONFIG.timeout,
    };

    const req = https.request(options, (res) => {
      const status = res.statusCode || 0;
      const chunks = [];

      res.on('data', (chunk) => chunks.push(chunk));
      res.on('end', () => {
        const raw = Buffer.concat(chunks).toString('utf8');
        let json;
        try {
          json = raw ? JSON.parse(raw) : null;
        } catch {
          reject(
            new AnimeinError(
              'NON_JSON',
              `Respons bukan JSON (HTTP ${status}): ${raw.replace(/\s+/g, ' ').slice(0, 180)}`,
              status,
              null
            )
          );
          return;
        }

        if (status >= 400 || !json) {
          reject(
            new AnimeinError(
              json?.code || 'UPSTREAM_ERROR',
              json?.message || `HTTP ${status}`,
              status,
              json
            )
          );
          return;
        }

        resolve(json);
      });
    });

    req.on('error', (err) => {
      reject(new AnimeinError('NETWORK_ERROR', err.message));
    });

    req.on('timeout', () => {
      req.destroy();
      reject(new AnimeinError('REQUEST_TIMEOUT', `Request timed out after ${CONFIG.timeout} ms`));
    });

    req.end();
  });
}

export async function home({ limit = 16, day = '' } = {}) {
  const currentDay = day || DAYS[new Date().getDay()];
  const res = await request('/3/2/home/data', { day: currentDay, limit });
  if (res.error || (res.status !== undefined && res.status !== 200)) {
    throw new AnimeinError('HOME_FAILED', res.message || 'Gagal memuat data beranda', res.status, res);
  }

  const d = res.data || {};
  return {
    day: currentDay,
    slider: (d.slider || []).map((s) => ({ ...s, image: cleanImageUrl(s.image) })),
    hot: (d.hot || []).map(normalizeMovie),
    new: (d.new || []).map(normalizeMovie),
    today: (d.today || []).map(normalizeMovie),
    popular: (d.popular || []).map(normalizeMovie),
    waiting: (d.waiting || []).map(normalizeMovie),
    random: (d.random || []).map(normalizeMovie),
    update: (d.update || d.today || []).map(normalizeMovie),
  };
}

export async function search(keyword, { page = 0, sort = 'views' } = {}) {
  if (!keyword || !String(keyword).trim()) {
    throw new AnimeinError('INVALID_INPUT', "Parameter 'keyword' wajib diisi.");
  }

  const res = await request('/3/2/explore/movie', {
    keyword: String(keyword).trim(),
    page,
    sort,
  });

  if (res.error || (res.status !== undefined && res.status !== 200)) {
    throw new AnimeinError('SEARCH_FAILED', res.message || 'Gagal mencari anime', res.status, res);
  }

  const list = res.data?.movie || [];
  return list.map(normalizeMovie);
}

export async function movies({ keyword = '', page = 0, sort = 'views', genreIn = '' } = {}) {
  const genre = Array.isArray(genreIn) ? genreIn.join(',') : genreIn;
  const res = await request('/3/2/explore/movie', {
    keyword: String(keyword || '').trim(),
    genre_in: genre,
    page,
    sort,
  });

  if (res.error || (res.status !== undefined && res.status !== 200)) {
    throw new AnimeinError('EXPLORE_FAILED', res.message || 'Gagal memuat katalog anime', res.status, res);
  }

  const list = res.data?.movie || [];
  return list.map(normalizeMovie);
}

export async function genres() {
  const res = await request('/3/2/explore/genre');
  if (res.error || (res.status !== undefined && res.status !== 200)) {
    throw new AnimeinError('GENRES_FAILED', res.message || 'Gagal memuat genre', res.status, res);
  }
  return res.data?.genre || [];
}

export async function movie(id) {
  if (!id) throw new AnimeinError('INVALID_ID', "Parameter 'id' wajib diisi.");
  const res = await request(`/3/2/movie/detail/${encodeURIComponent(id)}`);
  if (res.error || (res.status !== undefined && res.status !== 200)) {
    throw new AnimeinError('DETAIL_FAILED', res.message || 'Gagal memuat detail anime', res.status, res);
  }
  return res.data?.movie ? normalizeMovie(res.data.movie) : null;
}

export async function episodes(id, { page = 1, search: q = '' } = {}) {
  if (!id) throw new AnimeinError('INVALID_ID', "Parameter 'id' wajib diisi.");
  const query = {};
  if (page !== undefined && page !== null) query.page = page;
  if (q) query.search = q;

  const res = await request(`/3/2/movie/episode/${encodeURIComponent(id)}`, query);
  if (res.error || (res.status !== undefined && res.status !== 200)) {
    throw new AnimeinError('EPISODES_FAILED', res.message || 'Gagal memuat daftar episode', res.status, res);
  }

  const list = res.data?.episode || [];
  return list.map((ep) => ({
    ...ep,
    image: cleanImageUrl(ep.image),
  }));
}

export async function stream(episodeId) {
  if (!episodeId) throw new AnimeinError('INVALID_ID', "Parameter 'episodeId' wajib diisi.");
  const res = await request(`/3/2/episode/streamnew/${encodeURIComponent(episodeId)}`);
  if (res.error || (res.status !== undefined && res.status !== 200)) {
    throw new AnimeinError('STREAM_FAILED', res.message || 'Gagal memuat link streaming', res.status, res);
  }
  return res.data || null;
}

export const explore = movies;
export const movieDetail = movie;
export const episodeList = episodes;

export default {
  setTimeoutMs,
  guestInfo,
  AnimeinError,
  home,
  search,
  movies,
  explore,
  genres,
  movie,
  movieDetail,
  episodes,
  episodeList,
  stream,
};
