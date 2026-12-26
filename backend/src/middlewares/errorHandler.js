import { AnimeinError } from '../clients/animein.js';

export function notFoundHandler(_req, res) {
  res.status(404).json({
    ok: false,
    code: 'NOT_FOUND',
    message: 'Endpoint tidak ditemukan.',
  });
}

export function errorHandler(err, _req, res, _next) {
  if (err instanceof AnimeinError) {
    const status = Number.isInteger(err.status) && err.status >= 400 && err.status < 600
      ? err.status
      : 502;
    return res.status(status).json({
      ok: false,
      code: err.code || 'UPSTREAM_ERROR',
      message: err.message || 'Gagal menghubungi sumber data.',
    });
  }

  return res.status(500).json({
    ok: false,
    code: 'INTERNAL_ERROR',
    message: 'Terjadi kesalahan internal server.',
  });
}
