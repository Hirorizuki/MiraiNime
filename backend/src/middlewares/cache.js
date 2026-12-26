export function cdnCache(sMaxAge, staleWhileRevalidate) {
  return (_req, res, next) => {
    res.set(
      'Cache-Control',
      `public, s-maxage=${sMaxAge}, stale-while-revalidate=${staleWhileRevalidate}`
    );
    next();
  };
}

export function noStore(_req, res, next) {
  res.set('Cache-Control', 'private, no-store, no-cache, must-revalidate');
  next();
}
