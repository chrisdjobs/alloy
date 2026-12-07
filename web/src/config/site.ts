// Single source of truth for site-wide settings. Activating a download channel
// means flipping `enabled` to true and filling in its `url`: nothing else.
export const downloadChannelIds = ['apk', 'fdroid', 'playstore'] as const;

export type DownloadChannel = (typeof downloadChannelIds)[number];

export interface DownloadChannelConfig {
  enabled: boolean;
  url: string;
}

export const downloads: Record<DownloadChannel, DownloadChannelConfig> = {
  apk: { enabled: false, url: '' },
  fdroid: { enabled: false, url: '' },
  playstore: { enabled: false, url: '' },
};

export const site = {
  name: 'Alloy',
  // TBD: replace with the production domain before deploying.
  url: 'https://alloy.example.com',
  repoUrl: 'https://github.com/chrisdjobs/alloy',
  repoName: 'chrisdjobs/alloy',
  license: 'GPL-3.0',
  licenseUrl: 'https://github.com/chrisdjobs/alloy/blob/main/LICENSE',
  defaultLocale: 'es',
  locales: ['es', 'en'],
  downloads,
} as const;

export const downloadChannels = downloadChannelIds;
