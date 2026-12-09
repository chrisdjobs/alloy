import { es } from './es';
import { en } from './en';
import type { Dictionary, Lang } from './types';

export const dictionaries: Record<Lang, Dictionary> = { es, en };

export const getContent = (lang: Lang): Dictionary => dictionaries[lang];

export const localePaths: Record<Lang, string> = {
  es: '/',
  en: '/en/',
};

// Language toggles carry an explicit override so the other locale is reachable
// even when the browser's Accept-Language points back to the current one.
export const localeHref = (lang: Lang): string => (lang === 'es' ? '/?lang=es' : '/en/');

export const localeFromPath = (pathname: string): Lang =>
  pathname.startsWith('/en') ? 'en' : 'es';

export const otherLocale = (lang: Lang): Lang => (lang === 'es' ? 'en' : 'es');
