import { allowAdmin } from './access.mjs';
import { createClient } from 'npm:@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL');
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!supabaseUrl || !anonKey || !serviceRoleKey) {
      return jsonResponse(
        { error: 'Brakuje konfiguracji funkcji Supabase.' },
        500,
      );
    }

    const authorization = request.headers.get('Authorization') ?? '';
    const token = authorization.replace('Bearer ', '').trim();
    if (!token) {
      return jsonResponse({ error: 'Brak sesji administratora.' }, 401);
    }

    const userClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: `Bearer ${token}` } },
    });
    const {
      data: { user },
      error: userError,
    } = await userClient.auth.getUser(token);
    if (userError || !user?.email) {
      return jsonResponse({ error: 'Nie udało się sprawdzić sesji.' }, 401);
    }

    const { data: verified, error: claimsError } = await userClient.auth.getClaims(token);
    if (claimsError || !allowAdmin(user, verified?.claims, Deno.env.get('DOORKA_ADMIN_IDS'))) {
      return jsonResponse({ error: 'Wymagane konto administratora i drugi składnik logowania.' }, 403);
    }
    const serviceClient = createClient(supabaseUrl, serviceRoleKey);
    const body = await request.json();
    const email = String(body.email ?? '').trim().toLowerCase();
    const password = String(body.password ?? '');
    if (!email || password.length < 6) {
      return jsonResponse(
        { error: 'Podaj e-mail i hasło min. 6 znaków.' },
        400,
      );
    }

    const { data, error } = await serviceClient.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
      user_metadata: { created_by_admin: user.id },
    });
    if (error || !data.user) {
      return jsonResponse(
        { error: 'Nie udało się utworzyć użytkownika.' },
        400,
      );
    }

    const { error: profileError } = await serviceClient.from('profiles').upsert({
      id: data.user.id,
      email,
      role: 'agent',
    });

    if (profileError) {
      return jsonResponse({ error: 'Konto utworzone. Sprawdź zapis profilu.' }, 500);
    }

    return jsonResponse({
      id: data.user.id,
      email,
      email_confirmed: true,
    });
  } catch {
    return jsonResponse(
      { error: 'Nie udało się wykonać operacji.' },
      500,
    );
  }
});

function jsonResponse(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      'Content-Type': 'application/json',
    },
  });
}
