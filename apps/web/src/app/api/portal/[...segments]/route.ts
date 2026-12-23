import { NextRequest, NextResponse } from "next/server";
import { cookies } from "next/headers";

const SESSION_COOKIE = "physiong_session";
const SAFE_GETS = new Set(["patients", "appointments", "encounters", "organizations", "practitioners"]);
const SAFE_POSTS = new Set(["patients", "appointments", "appointments/bookings", "encounters"]);
const APPOINTMENT_STATUS_PATH = /^appointments\/[0-9a-f-]{36}\/status$/i;
const MAX_BODY_BYTES = 16 * 1024;

type RouteContext = { params: Promise<{ segments: string[] }> };

async function handle(request: NextRequest, context: RouteContext) {
  const path = (await context.params).segments.join("/");
  const method = request.method.toUpperCase();
  const allowed = method === "GET"
    ? SAFE_GETS.has(path)
    : method === "POST"
      ? SAFE_POSTS.has(path)
      : method === "PATCH" && APPOINTMENT_STATUS_PATH.test(path);
  if (!allowed) return NextResponse.json({ error: "This portal operation is not available." }, { status: 404, headers: { "Cache-Control": "no-store" } });

  if (method !== "GET") {
    const origin = request.headers.get("origin");
    const expectedOrigin = process.env.APP_BASE_URL ? new URL(process.env.APP_BASE_URL).origin : new URL(request.url).origin;
    if (!origin || origin !== expectedOrigin) return NextResponse.json({ error: "Request origin could not be verified." }, { status: 403, headers: { "Cache-Control": "no-store" } });
    const length = Number(request.headers.get("content-length") ?? 0);
    if (length > MAX_BODY_BYTES) return NextResponse.json({ error: "Request body is too large." }, { status: 413, headers: { "Cache-Control": "no-store" } });
  }

  const token = (await cookies()).get(SESSION_COOKIE)?.value;
  if (!token) return NextResponse.json({ error: "Authentication is required." }, { status: 401, headers: { "Cache-Control": "no-store" } });

  const apiBase = process.env.API_INTERNAL_URL ?? process.env.API_BASE_URL;
  if (!apiBase) return NextResponse.json({ error: "The PhysioNG API is not configured." }, { status: 503, headers: { "Cache-Control": "no-store" } });
  const apiRoot = apiBase.replace(/\/+$/, "").replace(/\/api\/v1$/i, "");
  const headers = new Headers({
    Authorization: `Bearer ${token}`,
    Accept: "application/json",
  });
  let body: string | undefined;
  if (method !== "GET") {
    if (!request.headers.get("content-type")?.toLowerCase().includes("application/json")) {
      return NextResponse.json({ error: "JSON content is required." }, { status: 415, headers: { "Cache-Control": "no-store" } });
    }
    const rawBody = await request.text();
    if (new TextEncoder().encode(rawBody).byteLength > MAX_BODY_BYTES) return NextResponse.json({ error: "Request body is too large." }, { status: 413, headers: { "Cache-Control": "no-store" } });
    try { body = JSON.stringify(JSON.parse(rawBody)); }
    catch { return NextResponse.json({ error: "A valid JSON body is required." }, { status: 400, headers: { "Cache-Control": "no-store" } }); }
    headers.set("Content-Type", "application/json");
  }

  const upstreamPath = path === "appointments/bookings" ? "appointments/bookings" : path;
  let upstream: Response;
  try {
    upstream = await fetch(`${apiRoot}/api/v1/${upstreamPath}`, {
      method,
      headers,
      body,
      cache: "no-store",
      redirect: "error",
      signal: AbortSignal.timeout(10_000),
    });
  } catch {
    return NextResponse.json({ error: "The PhysioNG service is temporarily unavailable." }, { status: 502, headers: { "Cache-Control": "no-store" } });
  }

  const responseBody = await upstream.text();
  return new NextResponse(responseBody, {
    status: upstream.status,
    headers: {
      "Content-Type": upstream.headers.get("content-type") ?? "application/json",
      "Cache-Control": "no-store, private",
      "X-Content-Type-Options": "nosniff",
    },
  });
}

export const GET = handle;
export const POST = handle;
export const PATCH = handle;
