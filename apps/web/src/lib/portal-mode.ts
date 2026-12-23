export const isLocalDemoMode =
  process.env.VERCEL_ENV !== "production" &&
  (process.env.NEXT_PUBLIC_DEMO_MODE === "true" ||
    (process.env.NODE_ENV !== "production" && process.env.NEXT_PUBLIC_DEMO_MODE !== "false"));

export const isApiPortalMode =
  process.env.NEXT_PUBLIC_PORTAL_DATA_MODE === "api" || !isLocalDemoMode;
