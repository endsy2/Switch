import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Lets live reload work at http://127.0.0.1:3010 when the portal runs in Docker.
  allowedDevOrigins: ["127.0.0.1"],
  cacheComponents: true,
  partialPrefetching: true,
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
};

export default nextConfig;
