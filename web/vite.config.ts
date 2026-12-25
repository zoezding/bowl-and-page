import react from "@vitejs/plugin-react";
import { defineConfig } from "vite";

const server = "http://127.0.0.1:8080";

export default defineConfig({
  plugins: [react()],
  server: {
    // In development Vite serves the page and passes these on to the Swift server.
    proxy: {
      "/api": server,
      "/auth": server,
      "/invite": server,
      "/health": server,
    },
  },
});
