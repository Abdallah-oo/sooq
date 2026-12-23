// New Supabase API keys: injected as JSON objects, e.g. {"default":"sb_secret_..."}
function readKey(envName: string): string | undefined {
  try {
    return JSON.parse(Deno.env.get(envName) ?? '{}')['default'];
  } catch {
    return undefined;
  }
}

export const getSecretKey = () => readKey('SUPABASE_SECRET_KEYS');
export const getPublishableKey = () => readKey('SUPABASE_PUBLISHABLE_KEYS');
