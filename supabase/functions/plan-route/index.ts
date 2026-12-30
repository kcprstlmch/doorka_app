import { createClient } from "npm:@supabase/supabase-js@2";
import { improve, valid, type Point } from "./planner.ts";

const headers = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Cache-Control": "no-store",
};
Deno.serve(async (req) => {
  const reply = (status: number, body: unknown = {}) =>
    Response.json(body, { status, headers });
  if (req.method === "OPTIONS") return new Response(null, { headers });
  if (req.method !== "POST") return reply(405);
  const token = req.headers.get("authorization")?.match(/^Bearer (.+)$/i)?.[1];
  if (!token) return reply(401);
  const db = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_ANON_KEY")!,
  );
  const {
    data: { user },
  } = await db.auth.getUser(token);
  if (!user || user.is_anonymous) return reply(401);
  const key = Deno.env.get("SIMPLE_ROUTING_API_KEY");
  if (!key) return reply(503);
  const body = await req.json().catch(() => null);
  const points: Point[] = body?.points;
  if (!valid(points)) return reply(400);
  const order = points.map((_, i) => i);
  const call = async (service: "route" | "table", query: string) => {
    const coords = order.map((i) => points[i].join(",")).join(";");
    const response = await fetch(
      `https://api.simplerouting.io/osrm/${service}/v1/driving/${coords}?${query}`,
      {
        headers: { Authorization: "Bearer " + key },
        signal: AbortSignal.timeout(12000),
      },
    );
    if (!response.ok) throw response.status;
    const result = await response.json();
    if (result.code !== "Ok") throw Error();
    return result;
  };
  try {
    if (body.optimize === true && points.length > 2)
      improve(order, (await call("table", "annotations=duration")).durations);
    const route = (
      await call("route", "overview=full&geometries=geojson&steps=false")
    ).routes[0];
    if (
      route.legs.length !== points.length - 1 ||
      !route.geometry.coordinates.length
    )
      throw Error();
    const { distance, duration, geometry } = route;
    return reply(200, {
      order,
      distance,
      duration,
      geometry,
      legs: route.legs.map(
        ({ distance, duration }: { distance: number; duration: number }) => ({
          distance,
          duration,
        }),
      ),
    });
  } catch (error) {
    return reply(error === 429 ? 429 : 502);
  }
});
