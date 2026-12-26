import animein, { AnimeinError } from '../clients/animein.js';
import { env, hasAnimeinCredentials } from '../config/env.js';
import { getStoredToken, saveStoredToken, deleteStoredToken } from './tokenStore.js';

animein.setTimeoutMs(env.animeinTimeoutMs);

export async function prepareGuest() {
  const now = Date.now();
  const cached = await getStoredToken('guest');

  if (cached?.token && cached.refresh_after && now < Number(cached.refresh_after)) {
    animein.setGuestToken(cached.token);
    return cached.token;
  }

  const info = await animein.guestInfo();
  await saveStoredToken({
    key: 'guest',
    token: info.guestToken,
    expiresAt: info.expiresAt || null,
    refreshAfter: info.refreshAt || now + 9 * 60 * 1000,
  });

  return info.guestToken;
}

export async function prepareServiceAuth() {
  await prepareGuest();

  const cached = await getStoredToken('service');
  if (cached?.token) {
    animein.setAccessToken(cached.token, cached.refresh_token || '');
    return;
  }

  if (!hasAnimeinCredentials()) {
    throw new AnimeinError(
      'SERVICE_CREDENTIALS_MISSING',
      'ANIMEIN_USER dan ANIMEIN_PASS belum diset di Environment Variables.',
      500
    );
  }

  const tokens = await animein.login(env.animeinUser, env.animeinPass, env.animeinDevice);
  await saveStoredToken({
    key: 'service',
    token: tokens.accessToken,
    refreshToken: tokens.refreshToken || null,
    expiresAt: tokens.expiresAt || null,
  });
}

export async function refreshOrReloginService() {
  const cached = await getStoredToken('service');

  if (cached?.refresh_token) {
    try {
      animein.setAccessToken(cached.token || 'expired', cached.refresh_token);
      const tokens = await animein.refresh();
      await saveStoredToken({
        key: 'service',
        token: tokens.accessToken,
        refreshToken: tokens.refreshToken || cached.refresh_token,
        expiresAt: tokens.expiresAt || null,
      });
      return;
    } catch {
      await deleteStoredToken('service');
    }
  }

  if (!hasAnimeinCredentials()) {
    throw new AnimeinError(
      'SERVICE_CREDENTIALS_MISSING',
      'ANIMEIN_USER dan ANIMEIN_PASS belum diset di Environment Variables.',
      500
    );
  }

  const tokens = await animein.login(env.animeinUser, env.animeinPass, env.animeinDevice);
  await saveStoredToken({
    key: 'service',
    token: tokens.accessToken,
    refreshToken: tokens.refreshToken || null,
    expiresAt: tokens.expiresAt || null,
  });
}
