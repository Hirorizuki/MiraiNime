import { Router } from 'express';
import animein from '../clients/animein.js';
import { cdnCache } from '../middlewares/cache.js';
import { prepareGuest } from '../services/authService.js';

const router = Router();

router.get('/home', cdnCache(300, 600), async (req, res, next) => {
  try {
    await prepareGuest();
    const limit = Number(req.query.limit) || 10;
    const day = String(req.query.day || 'RANDOM');
    const data = await animein.home({ limit, day });
    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});

router.get('/popular', cdnCache(300, 600), async (req, res, next) => {
  try {
    await prepareGuest();
    const limit = Number(req.query.limit) || 27;
    const genreIn = req.query.genre_in || '';
    const data = await animein.popular({ limit, genreIn });
    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});

router.get('/hot', cdnCache(300, 600), async (req, res, next) => {
  try {
    await prepareGuest();
    const limit = Number(req.query.limit) || 27;
    const genreIn = req.query.genre_in || '';
    const data = await animein.hot({ limit, genreIn });
    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});

router.get('/new', cdnCache(300, 600), async (req, res, next) => {
  try {
    await prepareGuest();
    const limit = Number(req.query.limit) || 27;
    const genreIn = req.query.genre_in || '';
    const data = await animein.newReleases({ limit, genreIn });
    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});

router.get('/random', cdnCache(60, 120), async (req, res, next) => {
  try {
    await prepareGuest();
    const limit = Number(req.query.limit) || 27;
    const genreIn = req.query.genre_in || '';
    const data = await animein.random({ limit, genreIn });
    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});

router.get('/latest', cdnCache(120, 300), async (req, res, next) => {
  try {
    await prepareGuest();
    const page = Number(req.query.page) || 1;
    const limit = Number(req.query.limit) || 10;
    const data = await animein.latestEpisodes({ page, limit });
    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});

export default router;
