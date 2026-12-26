import { AnimeinError } from '../clients/animein.js';

export function notFoundHandler(_req, res) {
  res.status(404).json({
    ok: false,
    code: 'NOT_FOUND',
    message: 'Endpoint tidak ditemukan.',
  });
}

export function errorHandler(err, req, res, _next) {
  const isAnimeinError =
    err instanceof AnimeinError || err?.name === 'AnimeinError';

  if (isAnimeinError) {
    const status =
      Number.isInteger(err.status) && err.status >= 400 && err.status < 600
        ? err.status
        : 502;

    console.error('[ANIMEIN_ERROR]', {
      method: req.method,
      path: req.originalUrl || req.url,
      status,
      code: err.code || 'UPSTREAM_ERROR',
      message: err.message,
    });

    return res.status(status).json({
      ok: false,
      code: err.code,
      message: err.message,
    });
  }

  console.error('[INTERNAL_ERROR]', {
    method: req.method,
    path: req.originalUrl || req.url,
    name: err?.name,
    code: err?.code,
    message: err?.message,
    stack: err?.stack,
  });

  return res.status(500).json({
    ok: false,
    code: err?.code || 'INTERNAL_ERROR',
    message: err?.message || 'Terjadi kesalahan internal server.',
  });
}
