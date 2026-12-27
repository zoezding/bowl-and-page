import react from "@vitejs/plugin-react";
import { defineConfig } from "vite";

const server = "http://127.0.0.1:8080";

export default defineConfig({
  plugins: [react()],
  server: {
    // The page takes its colours from design/, and its drawings and facts from content/.
    fs: { allow: [".."] },
    // In development Vite serves the page and passes these on to the Swift server.
    proxy: {
      "/api": server,
      "/auth": server,
      "/invite": server,
      // Only this address. "/health" would take "/health-data" along.
      "^/health$": server,
    },
  },
});
