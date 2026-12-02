import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return Response.json({ error: "Method not allowed" }, { status: 405, headers: corsHeaders });
  }

  const authorization = request.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) {
    return Response.json({ error: "Authentication required" }, { status: 401, headers: corsHeaders });
  }

  const url = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !anonKey || !serviceRoleKey) {
    return Response.json({ error: "Server configuration is incomplete" }, { status: 500, headers: corsHeaders });
  }

  const userClient = createClient(url, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: { user }, error: userError } = await userClient.auth.getUser();
  if (userError || !user) {
    return Response.json({ error: "Invalid session" }, { status: 401, headers: corsHeaders });
  }

  const adminClient = createClient(url, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: profile, error: profileError } = await adminClient
    .from("profiles")
    .select("role, restaurant_id")
    .eq("id", user.id)
    .maybeSingle();
  if (profileError) {
    return Response.json({ error: "Could not verify account type" }, { status: 500, headers: corsHeaders });
  }
  if (!profile) {
    return Response.json({ error: "Account profile was not found" }, { status: 404, headers: corsHeaders });
  }

  if (profile.role === "guest" && profile.restaurant_id === null) {
    // Guest accounts can be deleted directly.
  } else if (
    profile.restaurant_id &&
    ["admin", "chef", "waiter", "cook", "bartender"].includes(profile.role)
  ) {
    const { data: restaurant, error: restaurantError } = await adminClient
      .from("restaurants")
      .select("owner_id")
      .eq("id", profile.restaurant_id)
      .maybeSingle();
    if (restaurantError) {
      return Response.json({ error: "Could not verify restaurant ownership" }, { status: 500, headers: corsHeaders });
    }
    if (restaurant?.owner_id === user.id) {
      return Response.json(
        { error: "Restaurant owners must transfer or close the restaurant before deleting this account", code: "owner_transfer_required" },
        { status: 409, headers: corsHeaders },
      );
    }
  } else {
    return Response.json(
      { error: "This account type cannot be deleted through self-service" },
      { status: 409, headers: corsHeaders },
    );
  }

  const { error: deleteError } = await adminClient.auth.admin.deleteUser(user.id);
  if (deleteError) {
    return Response.json({ error: "Account deletion failed" }, { status: 500, headers: corsHeaders });
  }
  return Response.json({ deleted: true }, { status: 200, headers: corsHeaders });
});
