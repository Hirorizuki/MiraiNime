import { Router } from 'express';
import { noStore } from '../middlewares/cache.js';
import { hasAnimeinCredentials, hasSupabaseConfig } from '../config/env.js';

const router = Router();

router.get('/health', noStore, (_req, res) => {
  res.json({
    ok: true,
    data: {
      service: 'mirainime-backend',
      status: 'up',
      supabaseConfigured: hasSupabaseConfig(),
      animeinCredentialsConfigured: hasAnimeinCredentials(),
    },
  });
});

export default router;
