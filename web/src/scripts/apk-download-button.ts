// Client entry for the APK download button. It upgrades the server-rendered
// `releases/latest` link to the exact asset for the visitor's phone. Every
// failure path leaves the release page link in place.

import {
  formatBytes,
  isAbi,
  isAndroid,
  parseRelease,
  pickApkAsset,
  resolveAbi,
  type AbiDetection,
  type ArchitectureHints,
  type ApkAsset,
  type ReleaseInfo,
} from './download';

const CACHE_KEY = 'alloy:latest-release';
const CACHE_TTL_MS = 10 * 60 * 1000;
const API_ACCEPT = 'application/vnd.github+json';

interface UserAgentDataLike {
  platform?: string;
  getHighEntropyValues?: (hints: readonly string[]) => Promise<ArchitectureHints | null>;
}

const userAgentData = (): UserAgentDataLike | undefined =>
  (navigator as unknown as { userAgentData?: UserAgentDataLike }).userAgentData;

const readCachedRelease = (): ReleaseInfo | null => {
  try {
    const raw = sessionStorage.getItem(CACHE_KEY);
    if (raw === null) return null;

    const stored: unknown = JSON.parse(raw);
    if (typeof stored !== 'object' || stored === null) return null;

    const { savedAt, release } = stored as { savedAt?: unknown; release?: unknown };
    if (typeof savedAt !== 'number' || Date.now() - savedAt > CACHE_TTL_MS) return null;
    return parseRelease(release);
  } catch {
    // Storage can be blocked (private mode, embedded webviews): fetch instead.
    return null;
  }
};

const cacheRelease = (release: ReleaseInfo): void => {
  try {
    // Stored in the GitHub payload shape so `parseRelease` can validate it.
    const cached = { tag_name: release.tag, assets: release.assets };
    sessionStorage.setItem(CACHE_KEY, JSON.stringify({ savedAt: Date.now(), release: cached }));
  } catch {
    // Quota or storage blocked: the next visit just asks GitHub again.
  }
};

const loadRelease = async (apiUrl: string): Promise<ReleaseInfo | null> => {
  const cached = readCachedRelease();
  if (cached !== null) return cached;

  try {
    const response = await fetch(apiUrl, { headers: { Accept: API_ACCEPT } });
    if (!response.ok) return null;

    const payload: unknown = await response.json();
    const release = parseRelease(payload);
    if (release !== null) cacheRelease(release);
    return release;
  } catch {
    // Offline, CORS, rate limit or a malformed payload: keep the fallback link.
    return null;
  }
};

const detectAbi = async (): Promise<AbiDetection> => {
  try {
    const hints = await userAgentData()?.getHighEntropyValues?.(['architecture', 'bitness']);
    return resolveAbi(hints);
  } catch {
    // Only Chromium exposes this API and it may reject: default ABI, no claim.
    return resolveAbi(null);
  }
};

const fill = (template: string, values: Readonly<Record<string, string>>): string =>
  template.replace(/\{(\w+)\}/g, (match, key: string) => values[key] ?? match);

const renderVersions = (root: HTMLElement, release: ReleaseInfo): void => {
  const list = root.querySelector<HTMLElement>('[data-apk-versions-list]');
  const fallback = root.querySelector<HTMLElement>('[data-apk-versions-fallback]');
  if (list === null) return;

  let found = 0;
  list.querySelectorAll<HTMLElement>('[data-apk-version]').forEach((row) => {
    const abi = row.dataset.apkVersion ?? '';
    if (!isAbi(abi)) return;

    const asset: ApkAsset | null = pickApkAsset(release.assets, abi);
    if (asset === null) {
      row.hidden = true;
      return;
    }

    const link = row.querySelector<HTMLAnchorElement>('[data-apk-version-link]');
    const meta = row.querySelector<HTMLElement>('[data-apk-version-meta]');
    if (link === null || meta === null) return;

    link.href = asset.browser_download_url;
    link.title = asset.name;
    meta.textContent = formatBytes(asset.size);
    row.hidden = false;
    found += 1;
  });

  if (found > 0) {
    list.hidden = false;
    if (fallback !== null) fallback.hidden = true;
  }
};

const setup = async (root: HTMLElement): Promise<void> => {
  const link = root.querySelector<HTMLAnchorElement>('[data-apk-link]');
  const label = root.querySelector<HTMLElement>('[data-apk-label]');
  const status = root.querySelector<HTMLElement>('[data-apk-status]');
  if (link === null || label === null || status === null) return;

  const apiUrl = root.dataset.apiUrl ?? '';
  const releaseUrl = root.dataset.releaseUrl ?? link.href;
  const copy = {
    finding: root.dataset.finding ?? '',
    detected: root.dataset.detected ?? '',
    defaultNote: root.dataset.defaultNote ?? '',
    androidOnly: root.dataset.androidOnlyMessage ?? '',
    releaseCta: root.dataset.releaseCta ?? '',
    lookupFailed: root.dataset.lookupFailed ?? '',
    missingAsset: root.dataset.missingAsset ?? '',
    label: root.dataset.labelTemplate ?? '',
  };

  const setLabel = (text: string): void => {
    label.textContent = text;
  };
  const setStatus = (text: string): void => {
    status.textContent = text;
  };

  if (!isAndroid(userAgentData()?.platform ?? '', navigator.userAgent)) {
    // No direct download outside Android: keep the release page and say why.
    link.href = releaseUrl;
    setLabel(copy.releaseCta);
    setStatus(copy.androidOnly);
    root.querySelectorAll<HTMLElement>('[data-android-only]').forEach((element) => {
      element.hidden = true;
    });
    return;
  }

  setStatus(copy.finding);
  const [detection, release] = await Promise.all([detectAbi(), loadRelease(apiUrl)]);

  if (release === null) {
    setLabel(copy.releaseCta);
    setStatus(copy.lookupFailed);
    return;
  }

  renderVersions(root, release);

  const asset = pickApkAsset(release.assets, detection.abi);
  if (asset === null) {
    setLabel(copy.releaseCta);
    setStatus(fill(copy.missingAsset, { abi: detection.abi }));
    return;
  }

  link.href = asset.browser_download_url;
  setLabel(fill(copy.label, { tag: release.tag, abi: detection.abi }));
  setStatus(
    detection.detected ? fill(copy.detected, { abi: detection.abi }) : copy.defaultNote,
  );
};

/** Applies the download button behavior to every rendered instance. */
export const initApkDownload = (): void => {
  document.querySelectorAll<HTMLElement>('[data-apk-download]').forEach((root) => {
    void setup(root);
  });
};
