import os from 'node:os';
import path from 'node:path';
import { defineConfig } from 'astro/config';
import sitemap from '@astrojs/sitemap';

export default defineConfig({
  site: 'https://gpo-skill.pwrusr.com',
  output: 'static',
  integrations: [sitemap()],
  trailingSlash: 'always',
  vite: {
    cacheDir: path.join(os.tmpdir(), 'gpo-skill-vite-cache'),
  },
});
