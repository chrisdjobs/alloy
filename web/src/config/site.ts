// Single source of truth for site-wide settings. Activating a download channel
// means flipping `enabled` to true and filling in its `url`: nothing else.

const repoUrl = 'https://github.com/chrisdjobs/alloy';
const latestReleaseUrl = `${repoUrl}/releases/latest`;

export const downloadChannelIds = ['apk', 'fdroid', 'playstore'] as const;

export type DownloadChannel = (typeof downloadChannelIds)[number];

export interface DownloadChannelConfig {
  enabled: boolean;
  url: string;
}

export const downloads: Record<DownloadChannel, DownloadChannelConfig> = {
  apk: { enabled: true, url: latestReleaseUrl },
  fdroid: { enabled: false, url: '' },
  playstore: { enabled: false, url: '' },
};

export const site = {
  name: 'Alloy',
  // Production domain: canonical URLs, Open Graph and sitemap.
  url: 'https://alloy.dynamjobs.com',
  repoUrl,
  repoName: 'chrisdjobs/alloy',
  // The APK button upgrades this link to the exact asset; it stays the
  // fallback when JavaScript is off or the GitHub API fails.
  latestReleaseUrl,
  releasesUrl: `${repoUrl}/releases`,
  // GitHub REST API: CORS enabled, 60 requests/hour per IP without a token.
  releasesApiUrl: 'https://api.github.com/repos/chrisdjobs/alloy/releases/latest',
  license: 'GPL-3.0',
  licenseUrl: 'https://github.com/chrisdjobs/alloy/blob/main/LICENSE',
  defaultLocale: 'es',
  locales: ['es', 'en'],
  downloads,
} as const;

export const downloadChannels = downloadChannelIds;
