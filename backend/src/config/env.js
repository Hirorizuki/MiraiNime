export const env = {
  supabaseUrl: process.env.SUPABASE_URL || '',
  supabaseServiceKey: process.env.SUPABASE_SERVICE_ROLE_KEY || '',
  animeinUser: process.env.ANIMEIN_USER || '',
  animeinPass: process.env.ANIMEIN_PASS || '',
  animeinDevice: process.env.ANIMEIN_DEVICE || 'mirai-nime',
  animeinTimeoutMs: Number(process.env.ANIMEIN_TIMEOUT_MS) || 9000,
};

export function hasSupabaseConfig() {
  return Boolean(env.supabaseUrl && env.supabaseServiceKey);
}

export function hasAnimeinCredentials() {
  return Boolean(env.animeinUser && env.animeinPass);
}
