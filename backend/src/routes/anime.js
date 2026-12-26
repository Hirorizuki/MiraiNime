import { Router } from 'express';
import animein, { AnimeinError } from '../clients/animein.js';
import { cdnCache, noStore } from '../middlewares/cache.js';
import {
  prepareGuest,
  prepareServiceAuth,
  refreshOrReloginService,
} from '../services/authService.js';

const router = Router();

router.get('/movie/:id', cdnCache(1800, 3600), async (req, res, next) => {
  try {
    await prepareGuest();
    const data = await animein.movie(req.params.id);
    if (!data) {
      throw new AnimeinError('NOT_FOUND', 'Anime tidak ditemukan.', 404);
    }
    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});

router.get('/episodes/:id', cdnCache(300, 600), async (req, res, next) => {
  try {
    await prepareGuest();
    const page = Number(req.query.page) || 1;
    const search = String(req.query.search || '');
    const data = await animein.episodes(req.params.id, { page, search });
    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});

router.get('/stream/:episodeId', noStore, async (req, res, next) => {
  try {
    await prepareServiceAuth();

    let data;
    try {
      data = await animein.stream(req.params.episodeId);
    } catch (err) {
      const isAuthErr =
        err instanceof AnimeinError &&
        (err.status === 401 ||
          err.code === 'AUTH_REQUIRED' ||
          err.code === 'INVALID_ACCESS_TOKEN');

      if (!isAuthErr) throw err;

      await refreshOrReloginService();
      data = await animein.stream(req.params.episodeId);
    }

    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});

export default router;
