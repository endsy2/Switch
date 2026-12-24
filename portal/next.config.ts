import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Makes "next build" produce the small server.js that the container runs.
  output: "standalone",
  experimental: {
    // Room for a 5 MB car photo plus the rest of the form.
    serverActions: { bodySizeLimit: "6mb" },
  },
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
