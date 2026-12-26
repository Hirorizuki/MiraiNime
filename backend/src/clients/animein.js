import http2 from 'node:http2';
import { URL, URLSearchParams } from 'node:url';

const DEFAULT_BASE = 'https://alpha-api.animein.net';
const DEFAULT_ASSET_BASE = 'https://xyz-api.animein.net';
const DEFAULT_UA = 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36';

const TLS_OPTIONS = {
  ciphers: 'TLS_AES_128_GCM_SHA256:TLS_AES_256_GCM_SHA384:TLS_CHACHA20_POLY1305_SHA256:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-RSA-AES128-SHA:ECDHE-RSA-AES256-SHA:AES128-GCM-SHA256:AES256-GCM-SHA384:AES128-SHA:AES256-SHA',
  sigalgs: 'ecdsa_secp256r1_sha256:rsa_pss_rsae_sha256:rsa_pkcs1_sha256:ecdsa_secp384r1_sha384:rsa_pss_rsae_sha384:rsa_pkcs1_sha384:rsa_pss_rsae_sha512:rsa_pkcs1_sha512',
  ecdhCurve: 'X25519:P-256:P-384',
  minVersion: 'TLSv1.2',
  maxVersion: 'TLSv1.3',
};

export class AnimeinError extends Error {
  constructor(code, message, status, data) {
    super(message || code || 'AnimeinError');
    this.name = 'AnimeinError';
    this.code = code || 'ERROR';
    this.status = status ?? null;
    this.data = data ?? null;
  }
}

const state = {
  baseUrl: DEFAULT_BASE,
  assetBase: DEFAULT_ASSET_BASE,
  userAgent: DEFAULT_UA,
  timeout: 20000,
  appId: 'animein-apk',
  packageName: 'okeko.animein.stream',
  client: null,
  clientOrigin: '',
  guestToken: '',
  guestExpiresAt: 0,
  guestRefreshAt: 0,
  guestPromise: null,
  accessToken: '',
  refreshToken: '',
  accessExpiresAt: 0,
};

function normalizeOrigin(value) {
  const url = new URL(value);
  return url.origin;
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function getClient() {
  const origin = normalizeOrigin(state.baseUrl);
  if (state.client && !state.client.closed && !state.client.destroyed && state.clientOrigin === origin) {
    return state.client;
  }
  if (state.client) {
    try {
      state.client.close();
    } catch {}
  }
  const client = http2.connect(origin, TLS_OPTIONS);
  client.on('error', () => {});
  client.on('goaway', () => {
    if (state.client === client) {
      state.client = null;
      state.clientOrigin = '';
    }
  });
  client.on('close', () => {
    if (state.client === client) {
      state.client = null;
      state.clientOrigin = '';
    }
  });
  state.client = client;
  state.clientOrigin = origin;
  return client;
}

function buildPath(path, query) {
  let out = path.startsWith('/') ? path : `/${path}`;
  if (query && Object.keys(query).length) {
    const params = new URLSearchParams();
    for (const [key, value] of Object.entries(query)) {
      if (value === undefined || value === null) continue;
      params.append(key, String(value));
    }
    const serialized = params.toString();
    if (serialized) out += (out.includes('?') ? '&' : '?') + serialized;
  }
  return out;
}

function headersFor({ json, form, guest, access, extra, retry }) {
  const headers = {
    ':method': 'GET',
    accept: 'application/json',
    'accept-language': 'en-US,en;q=0.9',
    'user-agent': state.userAgent,
    'sec-ch-ua': '"Chromium";v="131", "Not_A Brand";v="24"',
    'sec-ch-ua-mobile': '?1',
    'sec-ch-ua-platform': '"Android"',
    'cache-control': 'no-cache',
    'x-requested-with': 'okeko.animein.stream',
  };
  if (retry) headers['x-retry'] = '1';
  if (json !== undefined) headers['content-type'] = 'application/json; charset=utf-8';
  if (form !== undefined) headers['content-type'] = 'application/x-www-form-urlencoded';
  if (guest) headers['x-guest-token'] = guest;
  if (access) headers.authorization = `Bearer ${access}`;
  if (extra) Object.assign(headers, extra);
  return headers;
}

async function transport(method, path, options = {}) {
  const { query, json, form, guest, access, extra, retry, rawPath } = options;
  const target = rawPath || buildPath(path, query);
  const body = json !== undefined ? JSON.stringify(json) : form !== undefined ? new URLSearchParams(form).toString() : undefined;
  const headers = headersFor({ json, form, guest, access, extra, retry });
  headers[':method'] = method.toUpperCase();
  headers[':path'] = target;

  const client = getClient();
  return await new Promise((resolve, reject) => {
    let settled = false;
    let status = 0;
    let responseHeaders = null;
    const chunks = [];
    const finish = (fn, value) => {
      if (settled) return;
      settled = true;
      fn(value);
    };
    let stream;
    try {
      stream = client.request(headers);
    } catch (error) {
      finish(reject, new AnimeinError('TRANSPORT_ERROR', error.message, null, null));
      return;
    }
    stream.setTimeout(state.timeout, () => {
      try {
        stream.close(http2.constants.NGHTTP2_CANCEL);
      } catch {}
      finish(reject, new AnimeinError('TIMEOUT', `Request timeout after ${state.timeout} ms`, null, null));
    });
    stream.on('response', (incoming) => {
      responseHeaders = incoming;
      status = Number(incoming[':status']) || 0;
    });
    stream.on('data', (chunk) => chunks.push(Buffer.from(chunk)));
    stream.on('end', () => {
      const text = Buffer.concat(chunks).toString('utf8');
      let parsed = null;
      try {
        parsed = text ? JSON.parse(text) : null;
      } catch {}
      finish(resolve, { status, headers: responseHeaders, text, json: parsed });
    });
    stream.on('error', (error) => {
      finish(reject, new AnimeinError('TRANSPORT_ERROR', error.message, null, null));
    });
    if (body !== undefined) stream.end(body);
    else stream.end();
  });
}

function parseGuestTokens(payload) {
  const tokens = payload?.data?.tokens;
  if (!tokens || !tokens.guest_token) {
    throw new AnimeinError('GUEST_AUTH_INVALID', 'Respons token tamu tidak valid', null, payload);
  }
  const now = Date.now();
  const expiresIn = Number(tokens.expires_in) || 600;
  const refreshAfter = Number(tokens.refresh_after) || Math.max(1, expiresIn - 60);
  state.guestToken = String(tokens.guest_token);
  state.guestExpiresAt = Number(tokens.expires_at) ? Number(tokens.expires_at) * 1000 : now + expiresIn * 1000;
  state.guestRefreshAt = now + refreshAfter * 1000;
  return state.guestToken;
}

async function fetchGuestToken() {
  const response = await transport('POST', '/auth/guest', {
    json: {
      app_id: state.appId,
      package_name: state.packageName,
      timestamp: Math.floor(Date.now() / 1000),
    },
  });
  if (!response.json || response.json.error) {
    const code = response.json?.code || 'GUEST_AUTH_FAILED';
    const message = response.json?.message || 'Gagal mengambil token tamu';
    throw new AnimeinError(code, message, response.status, response.json);
  }
  return parseGuestTokens(response.json);
}

export async function ensureGuest(force = false) {
  const now = Date.now();
  if (!force && state.guestToken && now < state.guestRefreshAt) return state.guestToken;
  if (state.guestPromise) return state.guestPromise;
  state.guestPromise = (async () => {
    try {
      return await fetchGuestToken();
    } finally {
      state.guestPromise = null;
    }
  })();
  return state.guestPromise;
}

function parseAccessTokens(payload) {
  const tokens = payload?.data?.tokens || payload?.data;
  if (!tokens || !tokens.access_token) {
    throw new AnimeinError('AUTH_INVALID', 'Respons token akses tidak valid', null, payload);
  }
  const now = Date.now();
  const expiresIn = Number(tokens.expires_in) || 0;
  state.accessToken = String(tokens.access_token);
  if (tokens.refresh_token) state.refreshToken = String(tokens.refresh_token);
  state.accessExpiresAt = Number(tokens.access_expires_at) ? Number(tokens.access_expires_at) * 1000 : expiresIn ? now + expiresIn * 1000 : 0;
  return { accessToken: state.accessToken, refreshToken: state.refreshToken, expiresAt: state.accessExpiresAt, tokens };
}

function envelopeError(response, fallbackCode) {
  const json = response.json;
  if (!json || typeof json !== 'object') {
    const snippet = String(response.text || '').replace(/\s+/g, ' ').slice(0, 180);
    return new AnimeinError('NON_JSON', `Respons bukan JSON (HTTP ${response.status}): ${snippet}`, response.status, null);
  }
  const code = json.code || json.error_code || fallbackCode || 'API_ERROR';
  const message = json.message || json.error_message || json.msg || `HTTP ${response.status}`;
  return new AnimeinError(code, message, response.status, json);
}

async function call(method, path, options = {}) {
  const needsGuest = options.guest !== false;
  let guest = '';
  if (needsGuest) guest = await ensureGuest();
  let access = options.access ? state.accessToken : '';
  if (options.access && !access) {
    throw new AnimeinError('AUTH_REQUIRED', 'Endpoint ini memerlukan login', 401, null);
  }

  const send = (retry) => transport(method, path, {
    ...options,
    guest,
    access,
    retry,
  });

  let response = await send(false);
  if (response.status === 401 && response.json) {
    const code = response.json.code;
    if (needsGuest && (code === 'GUEST_TOKEN_REQUIRED' || code === 'INVALID_GUEST_TOKEN')) {
      guest = await ensureGuest(true);
      response = await send(true);
    } else if (options.access && (code === 'AUTH_REQUIRED' || code === 'INVALID_ACCESS_TOKEN') && state.refreshToken) {
      await refresh();
      access = state.accessToken;
      response = await send(true);
    }
  }

  if (!response.json || response.json.error === true) {
    throw envelopeError(response, options.access ? 'AUTH_REQUIRED' : 'API_ERROR');
  }
  return response.json;
}

export function setBaseUrl(value) {
  state.baseUrl = normalizeOrigin(value);
  state.client = null;
  state.clientOrigin = '';
  state.guestToken = '';
  state.guestExpiresAt = 0;
  state.guestRefreshAt = 0;
  state.guestPromise = null;
}

export function setAssetBase(value) {
  state.assetBase = normalizeOrigin(value);
}

export function setUserAgent(value) {
  if (!value) throw new AnimeinError('INVALID_USER_AGENT', 'User agent tidak boleh kosong');
  state.userAgent = String(value);
}

export function setTimeoutMs(value) {
  const ms = Number(value);
  if (!Number.isFinite(ms) || ms <= 0) throw new AnimeinError('INVALID_TIMEOUT', 'Timeout harus angka positif');
  state.timeout = ms;
}

export function setApp({ appId, packageName } = {}) {
  if (appId) state.appId = String(appId);
  if (packageName) state.packageName = String(packageName);
}

export function setGuestToken(token) {
  if (!token) throw new AnimeinError('INVALID_TOKEN', 'Guest token tidak boleh kosong');
  state.guestToken = String(token);
  state.guestExpiresAt = 0;
  state.guestRefreshAt = Date.now() + 9 * 60 * 1000;
}

export function setAccessToken(accessToken, refreshToken = '') {
  if (!accessToken) throw new AnimeinError('INVALID_TOKEN', 'Access token tidak boleh kosong');
  state.accessToken = String(accessToken);
  state.refreshToken = refreshToken ? String(refreshToken) : '';
  state.accessExpiresAt = 0;
}

export function clearTokens() {
  state.accessToken = '';
  state.refreshToken = '';
  state.accessExpiresAt = 0;
  state.guestToken = '';
  state.guestExpiresAt = 0;
  state.guestRefreshAt = 0;
}

export function reset() {
  clearTokens();
  if (state.client) {
    try {
      state.client.close();
    } catch {}
  }
  state.client = null;
  state.clientOrigin = '';
}

export async function login(usernameOrEmail, password, deviceName = 'animein-node') {
  if (!usernameOrEmail || !password) throw new AnimeinError('INVALID_CREDENTIALS', 'Username dan password wajib diisi');
  const response = await transport('POST', '/auth/login', {
    form: {
      username_or_email: String(usernameOrEmail),
      password: String(password),
      device_name: String(deviceName),
    },
    guest: state.guestToken || undefined,
  });
  if (!response.json || response.json.error === true) throw envelopeError(response, 'INVALID_CREDENTIALS');
  return parseAccessTokens(response.json);
}

export async function refresh() {
  if (!state.refreshToken) throw new AnimeinError('NO_REFRESH_TOKEN', 'Refresh token belum tersedia');
  const response = await transport('POST', '/auth/refresh', {
    json: { refresh_token: state.refreshToken },
    guest: state.guestToken || undefined,
  });
  if (!response.json || response.json.error === true) {
    clearTokens();
    throw envelopeError(response, 'INVALID_REFRESH_TOKEN');
  }
  return parseAccessTokens(response.json);
}

export async function logout() {
  if (!state.accessToken) return { loggedOut: false };
  const response = await transport('POST', '/auth/logout', {
    guest: state.guestToken || undefined,
    access: state.accessToken,
  });
  clearTokens();
  if (!response.json) return { loggedOut: true, status: response.status };
  return { loggedOut: !response.json.error, status: response.status, json: response.json };
}

export function hasSession() {
  return Boolean(state.accessToken);
}

export async function request(method, path, { query, json, form, access, guest, headers } = {}) {
  return await call(method, path, { query, json, form, access, guest, extra: headers });
}

export async function guestInfo() {
  const token = await ensureGuest();
  return { guestToken: token, expiresAt: state.guestExpiresAt, refreshAt: state.guestRefreshAt };
}

export async function home({ limit = 10, day = 'RANDOM' } = {}) {
  const response = await call('GET', '/data/home/list', { query: { limit, day } });
  return response.data;
}

export async function movies({ keyword = '', genreIn = '', page = 1, sort = '', year, studio, type, season = '', query = {} } = {}) {
  if (year !== undefined && year !== null && year !== '') return await byYear(year, { page, sort, season, query });
  if (studio !== undefined && studio !== null && studio !== '') return await byStudio(studio, { page, sort, query });
  if (type !== undefined && type !== null && type !== '') return await byType(type, { page, sort, query });
  const genre = Array.isArray(genreIn) ? genreIn.join(',') : genreIn;
  const response = await call('GET', '/3/2/explore/movie', {
    query: { keyword: keyword ?? '', genre_in: genre, page, sort: sort ?? '', ...query },
  });
  return response.data?.movie || [];
}

export async function byGenre(genreId, { page = 1, sort = '', query = {} } = {}) {
  if (genreId === undefined || genreId === null || genreId === '') throw new AnimeinError('INVALID_ID', 'ID genre wajib diisi');
  const response = await call('GET', '/3/2/explore/movie_genre', {
    query: { id_genre: genreId, page, sort: sort ?? '', ...query },
  });
  return response.data?.movie || [];
}

export async function byYear(year, { page = 1, sort = '', season = '', query = {} } = {}) {
  if (!year) throw new AnimeinError('INVALID_YEAR', 'Tahun wajib diisi');
  const response = await call('GET', '/3/2/explore/movie_year', {
    query: { year, season: season ?? '', page, sort: sort ?? '', ...query },
  });
  return response.data?.movie || [];
}

export async function byStudio(studio, { page = 1, sort = '', query = {} } = {}) {
  if (!studio) throw new AnimeinError('INVALID_STUDIO', 'Studio wajib diisi');
  const response = await call('GET', '/3/2/explore/movie_studio', {
    query: { studio, page, sort: sort ?? '', ...query },
  });
  return response.data?.movie || [];
}

export async function byType(type, { page = 1, sort = '', query = {} } = {}) {
  if (!type) throw new AnimeinError('INVALID_TYPE', 'Tipe wajib diisi');
  const response = await call('GET', '/3/2/explore/movie_type', {
    query: { type, page, sort: sort ?? '', ...query },
  });
  return response.data?.movie || [];
}

export async function search(keyword, options = {}) {
  return await movies({ ...options, keyword: keyword ?? '' });
}

export const explore = movies;
export const movieDetail = movie;
export const episodeList = episodes;

export async function movie(id) {
  if (!id) throw new AnimeinError('INVALID_ID', 'ID movie wajib diisi');
  const response = await call('GET', `/3/2/movie/detail/${encodeURIComponent(id)}`);
  return response.data?.movie || null;
}

export async function episodes(id, { page = 1, search = '' } = {}) {
  if (!id) throw new AnimeinError('INVALID_ID', 'ID movie wajib diisi');
  const response = await call('GET', `/3/2/movie/episode/${encodeURIComponent(id)}`, { query: { page, search } });
  return response.data?.episode || [];
}

export async function stream(episodeId) {
  if (!episodeId) throw new AnimeinError('INVALID_ID', 'ID episode wajib diisi');
  const response = await call('GET', `/3/2/episode/streamnew/${encodeURIComponent(episodeId)}`, { access: true });
  return response.data || null;
}

export async function episodeUpdater({ page = 1, query = {} } = {}) {
  const response = await call('GET', '/3/2/episode/updater', { query: { page, ...query } });
  return response.data;
}

export async function popular({ limit = 27, genreIn = '' } = {}) {
  return await movieSection('/3/2/home/popular', { limit, genreIn });
}

export async function hot({ limit = 27, genreIn = '' } = {}) {
  return await movieSection('/3/2/home/hot', { limit, genreIn });
}

export async function newReleases({ limit = 27, genreIn = '' } = {}) {
  return await movieSection('/3/2/home/new', { limit, genreIn });
}

export async function random({ limit = 27, genreIn = '' } = {}) {
  return await movieSection('/3/2/home/random', { limit, genreIn });
}

async function movieSection(path, { limit = 27, genreIn = '' } = {}) {
  const genre = Array.isArray(genreIn) ? genreIn.join(',') : genreIn;
  const response = await call('GET', path, { query: { limit, genre_in: genre } });
  return response.data?.movie || [];
}

export async function latestEpisodes({ page = 1, limit = 10 } = {}) {
  const response = await call('GET', '/data/home/list_new_episode', { query: { page, limit } });
  return response.data?.movie || [];
}

export async function trailers({ page = 1, limit } = {}) {
  const response = await call('GET', '/data/trailer/list', { query: { page, limit } });
  return response.data?.movie || [];
}

export async function schedule(day = 'SENIN', { page = 1, query = {} } = {}) {
  const response = await call('GET', '/3/2/schedule/data', { query: { day, page, ...query } });
  return response.data?.movie || [];
}

export async function genres() {
  const response = await call('GET', '/3/2/explore/genre');
  return response.data?.genre || [];
}

export async function years() {
  const response = await call('GET', '/3/2/explore/year');
  return response.data?.year || [];
}

export async function exploreGenre(genreId, options = {}) {
  return await byGenre(genreId, options);
}

export async function setup() {
  const response = await call('GET', '/data/setup/data');
  return response.data;
}

export async function apkUpdate() {
  const response = await call('GET', '/data/apk/update');
  return response.data;
}

export async function maintenance() {
  const response = await transport('GET', '/maintenance', {});
  if (!response.json) return { maintenance: null, status: response.status };
  return { maintenance: response.json.error === true, message: response.json.message, data: response.json.data, status: response.status };
}

export function assetUrl(path) {
  if (!path) return path;
  if (/^https?:\/\//i.test(path)) return path;
  const clean = String(path).replace(/^\/+/, '');
  return `${state.assetBase}/${clean}`;
}

export function currentConfig() {
  return {
    baseUrl: state.baseUrl,
    assetBase: state.assetBase,
    userAgent: state.userAgent,
    timeout: state.timeout,
    appId: state.appId,
    packageName: state.packageName,
    hasGuestToken: Boolean(state.guestToken),
    guestExpiresAt: state.guestExpiresAt,
    guestRefreshAt: state.guestRefreshAt,
    hasSession: Boolean(state.accessToken),
    accessExpiresAt: state.accessExpiresAt,
    hasRefreshToken: Boolean(state.refreshToken),
  };
}

export default {
  AnimeinError,
  ensureGuest,
  guestInfo,
  login,
  refresh,
  logout,
  hasSession,
  request,
  home,
  movies,
  search,
  explore,
  byGenre,
  byYear,
  byStudio,
  byType,
  movie,
  movieDetail,
  episodes,
  episodeList,
  stream,
  episodeUpdater,
  popular,
  hot,
  newReleases,
  random,
  latestEpisodes,
  trailers,
  schedule,
  genres,
  years,
  exploreGenre,
  setup,
  apkUpdate,
  maintenance,
  assetUrl,
  setBaseUrl,
  setAssetBase,
  setUserAgent,
  setTimeoutMs,
  setApp,
  setGuestToken,
  setAccessToken,
  clearTokens,
  reset,
  currentConfig,
};
