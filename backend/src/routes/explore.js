import { Router } from 'express';
import animein from '../clients/animein.js';
import { cdnCache } from '../middlewares/cache.js';
import { prepareGuest } from '../services/authService.js';

const router = Router();

router.get('/search', cdnCache(180, 360), async (req, res, next) => {
  try {
    await prepareGuest();
    const keyword = String(req.query.q ?? req.query.keyword ?? '');
    const page = Number(req.query.page) || 1;
    const sort = String(req.query.sort || '');
    const genreIn = req.query.genre_in || '';
    const data = await animein.movies({ keyword, page, sort, genreIn });
    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});

router.get('/explore', cdnCache(300, 600), async (req, res, next) => {
  try {
    await prepareGuest();
    const page = Number(req.query.page) || 1;
    const sort = String(req.query.sort || '');
    const { genre, genre_id, year, season, studio, type } = req.query;

    let data;
    if (genre_id) {
      data = await animein.byGenre(String(genre_id), { page, sort });
    } else if (year) {
      data = await animein.byYear(String(year), { page, sort, season: String(season || '') });
    } else if (studio) {
      data = await animein.byStudio(String(studio), { page, sort });
    } else if (type) {
      data = await animein.byType(String(type).toUpperCase(), { page, sort });
    } else {
      data = await animein.movies({ genreIn: genre || '', page, sort });
    }

    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});

router.get('/schedule', cdnCache(600, 1200), async (req, res, next) => {
  try {
    await prepareGuest();
    const day = String(req.query.day || 'SENIN').toUpperCase();
    const page = Number(req.query.page) || 1;
    const data = await animein.schedule(day, { page });
    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});

router.get('/genres', cdnCache(86400, 86400), async (_req, res, next) => {
  try {
    await prepareGuest();
    const data = await animein.genres();
    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});

router.get('/years', cdnCache(86400, 86400), async (_req, res, next) => {
  try {
    await prepareGuest();
    const data = await animein.years();
    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});

export default router;
