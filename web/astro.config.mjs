import { defineConfig } from 'astro/config';
import sitemap from '@astrojs/sitemap';
import vercel from '@astrojs/vercel';
import tailwindcss from '@tailwindcss/vite';
import { site } from './src/config/site';

export default defineConfig({
  site: site.url,
  // Astro 7 dropped the old `output: 'hybrid'`: static output keeps every page
  // prerendered unless a page opts out with `export const prerender = false`,
  // which is what the language middleware needs at request time.
  output: 'static',
  i18n: {
    defaultLocale: site.defaultLocale,
    locales: [...site.locales],
    routing: {
      prefixDefaultLocale: false,
    },
  },
  // Enable Vercel's Image Optimization API so astro:assets `/_image` requests
  // work in production (they 500 without it) while keeping avif/webp + srcset.
  adapter: vercel({ imageService: true }),
  integrations: [
    // On-demand locale pages are not prerendered, so list them explicitly.
    sitemap({
      customPages: [`${site.url}/`, `${site.url}/en/`],
    }),
  ],
  vite: {
    plugins: [tailwindcss()],
  },
});
