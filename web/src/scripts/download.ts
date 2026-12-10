// Pure helpers for the APK download button. No DOM, storage or network here,
// so the architecture mapping and the asset selection can be tested alone.

export type Abi = 'armeabi-v7a' | 'arm64-v8a' | 'x86_64';

/** arm64-v8a covers almost every Android phone in use today. */
export const DEFAULT_ABI: Abi = 'arm64-v8a';

/** Most common first: this is also the order of the manual version list. */
export const ABIS: readonly Abi[] = ['arm64-v8a', 'armeabi-v7a', 'x86_64'];

export interface ArchitectureHints {
  architecture?: string | null;
  bitness?: string | null;
}

export interface AbiDetection {
  abi: Abi;
  detected: boolean;
}

export interface ApkAsset {
  name: string;
  size: number;
  browser_download_url: string;
}

export interface ReleaseInfo {
  tag: string;
  assets: ApkAsset[];
}

const isRecord = (value: unknown): value is Record<string, unknown> =>
  typeof value === 'object' && value !== null;

/**
 * Chromium's `architecture` / `bitness` hints, mapped to the ABIs we publish.
 * Anything else returns null and leaves the decision to `resolveAbi`.
 */
export const abiFromHints = (hints: ArchitectureHints): Abi | null => {
  const architecture = hints.architecture?.toLowerCase();
  if (architecture === 'arm') {
    return hints.bitness === '32' ? 'armeabi-v7a' : 'arm64-v8a';
  }
  if (architecture === 'x86') return 'x86_64';
  return null;
};

/** Best-effort detection: unknown or missing hints fall back to the default ABI. */
export const resolveAbi = (hints: ArchitectureHints | null | undefined): AbiDetection => {
  const abi = hints ? abiFromHints(hints) : null;
  return abi === null ? { abi: DEFAULT_ABI, detected: false } : { abi, detected: true };
};

export const isAbi = (value: string): value is Abi => (ABIS as readonly string[]).includes(value);

/** The release workflow names every APK `alloy-<versionName>-<abi>.apk`. */
export const apkAbiFromName = (name: string): Abi | null =>
  ABIS.find((abi) => name.endsWith(`-${abi}.apk`)) ?? null;

export const pickApkAsset = (assets: readonly ApkAsset[], abi: Abi): ApkAsset | null =>
  assets.find((asset) => asset.name.endsWith(`-${abi}.apk`)) ?? null;

/** The installable assets of a release, in `ABIS` order. */
export const apkAssets = (assets: readonly ApkAsset[]): ApkAsset[] =>
  ABIS.map((abi) => pickApkAsset(assets, abi)).filter((asset): asset is ApkAsset => asset !== null);

/**
 * Where the main button points: the matching APK when the release has it and
 * the release page otherwise, so a partial or failed release keeps working.
 */
export const downloadUrlFor = (release: ReleaseInfo | null, abi: Abi, releaseUrl: string): string =>
  release === null ? releaseUrl : (pickApkAsset(release.assets, abi)?.browser_download_url ?? releaseUrl);

export const formatBytes = (bytes: number): string => {
  if (!Number.isFinite(bytes) || bytes <= 0) return '';
  return `${(bytes / 1_000_000).toFixed(1)} MB`;
};

const parseAsset = (value: unknown): ApkAsset | null => {
  if (!isRecord(value)) return null;
  const { name, size, browser_download_url: url } = value;
  if (typeof name !== 'string' || typeof url !== 'string') return null;
  if (apkAbiFromName(name) === null) return null;
  return {
    name,
    size: typeof size === 'number' && Number.isFinite(size) ? size : 0,
    browser_download_url: url,
  };
};

/** Reads the GitHub release payload (or a cached copy) without trusting it. */
export const parseRelease = (value: unknown): ReleaseInfo | null => {
  if (!isRecord(value)) return null;
  const { tag_name: tag, assets } = value;
  if (typeof tag !== 'string' || tag.length === 0 || !Array.isArray(assets)) return null;
  return {
    tag,
    assets: assets
      .map(parseAsset)
      .filter((asset): asset is ApkAsset => asset !== null),
  };
};

/** `navigator.userAgentData.platform` is "Android" on Android; other browsers only have the UA. */
export const isAndroid = (platform: string, userAgent: string): boolean =>
  /android/i.test(platform) || /android/i.test(userAgent);
