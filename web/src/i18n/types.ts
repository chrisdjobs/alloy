import type { DownloadChannel } from '../config/site';

export type Lang = 'es' | 'en';

export interface Showcase {
  id: string;
  eyebrow: string;
  title: string;
  body: string;
  bullets: string[];
  mockupLabel: string;
}

export interface Detail {
  title: string;
  body: string;
}

export interface FaqItem {
  question: string;
  answer: string;
}

export interface ChannelCopy {
  name: string;
  note: string;
}

export interface Dictionary {
  meta: {
    title: string;
    description: string;
  };
  nav: {
    features: string;
    download: string;
    faq: string;
    github: string;
    language: string;
  };
  hero: {
    eyebrow: string;
    title: string;
    subtitle: string;
    download: string;
    downloadOptions: string;
    github: string;
    mockupLabel: string;
  };
  showcases: Showcase[];
  grid: {
    title: string;
  };
  details: {
    title: string;
    subtitle: string;
    items: Detail[];
  };
  download: {
    title: string;
    subtitle: string;
    comingSoon: string;
    channels: Record<DownloadChannel, ChannelCopy>;
    apkCta: string;
    /** `{tag}` and `{abi}` are replaced on the client. */
    apkTemplate: string;
    finding: string;
    /** `{abi}` is replaced on the client. */
    detected: string;
    defaultNote: string;
    /** `{abi}` is replaced on the client. */
    missingAsset: string;
    lookupFailed: string;
    androidOnly: string;
    releasePageCta: string;
    otherVersions: string;
    allVersions: string;
    unknownSources: string;
    githubCta: string;
    sourceNote: string;
  };
  faq: {
    title: string;
    items: FaqItem[];
  };
  privacy: {
    title: string;
    body: string;
    points: string[];
  };
  footer: {
    tagline: string;
    repo: string;
    license: string;
    language: string;
    madeWith: string;
  };
  common: {
    openInNewTab: string;
    skipToContent: string;
  };
}
