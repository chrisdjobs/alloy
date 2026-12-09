import type { MiddlewareHandler } from 'astro';
import type { Lang } from './i18n/types';

const isLang = (value: string | null): value is Lang => value === 'es' || value === 'en';

// Browser preferences: highest q wins, unknown languages are skipped, and a
// visitor without Spanish or English gets English.
const preferredLang = (header: string | null): Lang => {
  if (!header) return 'en';

  const ranked = header
    .split(',')
    .map((part) => {
      const [tag, ...params] = part.trim().split(';');
      const q = params.map((param) => param.trim()).find((param) => param.startsWith('q='));
      const quality = q ? Number.parseFloat(q.slice(2)) : 1;
      return { tag: tag.toLowerCase(), quality: Number.isFinite(quality) ? quality : 0 };
    })
    .sort((a, b) => b.quality - a.quality);

  for (const { tag } of ranked) {
    const base = tag.split('-')[0];
    if (base === 'es' || base === 'en') return base;
  }

  return 'en';
};

export const onRequest: MiddlewareHandler = (context, next) => {
  const { pathname, searchParams } = context.url;

  // Static files and internal endpoints keep their own path.
  if (pathname.includes('.') || pathname.startsWith('/_')) {
    return next();
  }

  // The /en/ prefix is an explicit English request and always wins.
  if (pathname === '/en' || pathname.startsWith('/en/')) {
    return next();
  }

  // `?lang=` is a manual override (used by the language toggle) so Spanish
  // stays reachable even when the browser asks for English.
  const override = searchParams.get('lang');
  const lang = isLang(override)
    ? override
    : preferredLang(context.request.headers.get('accept-language'));

  return lang === 'en' ? next(`/en${pathname}`) : next();
};
