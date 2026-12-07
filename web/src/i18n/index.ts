import { es } from './es';
import { en } from './en';
import type { Dictionary, Lang } from './types';

export const dictionaries: Record<Lang, Dictionary> = { es, en };

export const getContent = (lang: Lang): Dictionary => dictionaries[lang];

export const localePaths: Record<Lang, string> = {
  es: '/',
  en: '/en/',
};

export const localeFromPath = (pathname: string): Lang =>
  pathname.startsWith('/en') ? 'en' : 'es';

export const otherLocale = (lang: Lang): Lang => (lang === 'es' ? 'en' : 'es');
