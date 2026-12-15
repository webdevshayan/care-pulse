/// <reference types="vitest" />
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// The dashboard is deployed to GitHub Pages at
// https://webdevshayan.github.io/care-pulse/ so every asset URL must live
// under the /care-pulse/ base path.
export default defineConfig({
  base: '/care-pulse/',
  plugins: [react()],
  // Inline empty PostCSS config: Emotion handles styling at runtime, and this
  // stops Vite from scanning upward for unrelated postcss.config files.
  css: {
    postcss: {
      plugins: [],
    },
  },
  test: {
    environment: 'jsdom',
    globals: true,
    setupFiles: './src/tests/setup.ts',
  },
});
