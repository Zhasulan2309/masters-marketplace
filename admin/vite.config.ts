import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// В dev запросы /api уходят на бэк, поэтому CORS в браузере не мешает
export default defineConfig({
  plugins: [react()],
  server: {
    port: 5173,
    proxy: {
      '/api': 'http://localhost:8080',
    },
  },
});
