import { createClient } from '@supabase/supabase-js';
import { env, hasSupabaseConfig } from '../config/env.js';

let supabase = null;

function getClient() {
  if (!hasSupabaseConfig()) return null;
  if (!supabase) {
    supabase = createClient(env.supabaseUrl, env.supabaseServiceKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
  }
  return supabase;
}

export async function getStoredToken(key) {
  const db = getClient();
  if (!db) return null;

  const { data, error } = await db
    .from('api_tokens')
    .select('key, token, refresh_token, expires_at, refresh_after, updated_at')
    .eq('key', key)
    .maybeSingle();

  if (error || !data) return null;
  return data;
}

export async function saveStoredToken({ key, token, refreshToken = null, expiresAt = null, refreshAfter = null }) {
  const db = getClient();
  if (!db || !token) return;

  await db.from('api_tokens').upsert(
    {
      key,
      token,
      refresh_token: refreshToken,
      expires_at: expiresAt,
      refresh_after: refreshAfter,
      updated_at: new Date().toISOString(),
    },
    { onConflict: 'key' }
  );
}

export async function deleteStoredToken(key) {
  const db = getClient();
  if (!db) return;
  await db.from('api_tokens').delete().eq('key', key);
}
