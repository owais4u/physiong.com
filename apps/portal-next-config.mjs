import path from "node:path";

export function portalConfig(name) {
  const root = path.resolve(process.cwd(), "../..");
  return {
    output: "standalone",
    outputFileTracingRoot: root,
    turbopack: { root },
    assetPrefix: process.env.NODE_ENV === "development" ? undefined : `/assets/${name}`,
    images: { unoptimized: true },
    poweredByHeader: false,
    allowedDevOrigins: ["127.0.0.1"],
  };
}
