import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Makes "next build" produce the small server.js that the container runs.
  output: "standalone",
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
