import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.45.4';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
};

const adminEmail = 'kcprstlmch@gmail.com';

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

    const serviceClient = createClient(supabaseUrl, serviceRoleKey);
    const { data: profile } = await serviceClient
      .from('profiles')
      .select('role')
      .eq('id', user.id)
      .maybeSingle();
    const isAdmin =
      user.email.toLowerCase() === adminEmail ||
      String(profile?.role ?? '').toLowerCase() === 'admin';
    if (!isAdmin) {
      return jsonResponse({ error: 'Tylko admin może tworzyć konta.' }, 403);
    }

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
        { error: error?.message ?? 'Nie udało się utworzyć użytkownika.' },
        400,
      );
    }

    await serviceClient.from('profiles').upsert({
      id: data.user.id,
      email,
      role: 'agent',
    });

    return jsonResponse({
      id: data.user.id,
      email,
      email_confirmed: true,
    });
  } catch (error) {
    return jsonResponse(
      { error: error instanceof Error ? error.message : String(error) },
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
