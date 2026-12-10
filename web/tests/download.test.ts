// Unit tests for the pure helpers behind the APK download button.
// Run with `pnpm run test` (Node's built-in test runner, no dependency).

import assert from 'node:assert/strict';
import { test } from 'node:test';
import {
  abiFromHints,
  apkAbiFromName,
  apkAssets,
  DEFAULT_ABI,
  downloadUrlFor,
  formatBytes,
  isAndroid,
  parseRelease,
  pickApkAsset,
  resolveAbi,
  type ApkAsset,
  type ReleaseInfo,
} from '../src/scripts/download.ts';

const RELEASE_URL = 'https://github.com/chrisdjobs/alloy/releases/latest';
const TAG = 'v0.2.0';
const DOWNLOAD_BASE = `https://github.com/chrisdjobs/alloy/releases/download/${TAG}`;

const asset = (name: string, size = 1): ApkAsset => ({
  name,
  size,
  browser_download_url: `${DOWNLOAD_BASE}/${name}`,
});

const release: ReleaseInfo = {
  tag: TAG,
  assets: [
    asset('alloy-0.2.0-arm64-v8a.apk', 29_046_092),
    asset('alloy-0.2.0-armeabi-v7a.apk', 27_229_026),
    asset('alloy-0.2.0-x86_64.apk', 30_448_261),
    asset('latest.json', 3_755),
  ],
};

test('arm + bitness 32 maps to armeabi-v7a', () => {
  assert.equal(abiFromHints({ architecture: 'arm', bitness: '32' }), 'armeabi-v7a');
});

test('arm with any other bitness maps to arm64-v8a', () => {
  assert.equal(abiFromHints({ architecture: 'arm', bitness: '64' }), 'arm64-v8a');
  assert.equal(abiFromHints({ architecture: 'arm' }), 'arm64-v8a');
  assert.equal(abiFromHints({ architecture: 'arm', bitness: '16' }), 'arm64-v8a');
});

test('x86 maps to x86_64 regardless of bitness', () => {
  assert.equal(abiFromHints({ architecture: 'x86', bitness: '64' }), 'x86_64');
  assert.equal(abiFromHints({ architecture: 'x86', bitness: '32' }), 'x86_64');
});

test('architecture matching is case-insensitive', () => {
  assert.equal(abiFromHints({ architecture: 'ARM', bitness: '32' }), 'armeabi-v7a');
});

test('unknown or empty hints return null', () => {
  assert.equal(abiFromHints({ architecture: 'mips' }), null);
  assert.equal(abiFromHints({ architecture: '' }), null);
  assert.equal(abiFromHints({}), null);
  assert.equal(abiFromHints({ architecture: null, bitness: null }), null);
});

test('missing hints fall back to arm64-v8a and are marked as not detected', () => {
  assert.deepEqual(resolveAbi(undefined), { abi: DEFAULT_ABI, detected: false });
  assert.deepEqual(resolveAbi(null), { abi: 'arm64-v8a', detected: false });
  assert.deepEqual(resolveAbi({ architecture: 'unknown' }), { abi: 'arm64-v8a', detected: false });
});

test('known hints are marked as detected', () => {
  assert.deepEqual(resolveAbi({ architecture: 'arm', bitness: '32' }), {
    abi: 'armeabi-v7a',
    detected: true,
  });
  assert.deepEqual(resolveAbi({ architecture: 'x86' }), { abi: 'x86_64', detected: true });
});

test('asset names are matched by the -<abi>.apk suffix', () => {
  assert.equal(apkAbiFromName('alloy-0.2.0-arm64-v8a.apk'), 'arm64-v8a');
  assert.equal(apkAbiFromName('alloy-0.2.0-armeabi-v7a.apk'), 'armeabi-v7a');
  assert.equal(apkAbiFromName('alloy-0.2.0-x86_64.apk'), 'x86_64');
  assert.equal(apkAbiFromName('latest.json'), null);
  assert.equal(apkAbiFromName('alloy-0.2.0-arm64-v8a.apk.sha256'), null);
});

test('the matching asset is picked and other files are ignored', () => {
  const picked = pickApkAsset(release.assets, 'arm64-v8a');
  assert.equal(picked?.name, 'alloy-0.2.0-arm64-v8a.apk');
  assert.equal(picked?.browser_download_url, `${DOWNLOAD_BASE}/alloy-0.2.0-arm64-v8a.apk`);
  assert.equal(pickApkAsset(release.assets, 'x86_64')?.name, 'alloy-0.2.0-x86_64.apk');
});

test('the asset list keeps ABIS order and drops duplicates', () => {
  const assets = [...release.assets, asset('alloy-0.2.0-arm64-v8a.apk', 99)];
  assert.deepEqual(
    apkAssets(assets).map((item) => item.name),
    [
      'alloy-0.2.0-arm64-v8a.apk',
      'alloy-0.2.0-armeabi-v7a.apk',
      'alloy-0.2.0-x86_64.apk',
    ],
  );
});

test('a release without the detected ABI falls back to the release page', () => {
  const partial: ReleaseInfo = {
    tag: TAG,
    assets: [asset('alloy-0.2.0-armeabi-v7a.apk')],
  };

  assert.equal(pickApkAsset(partial.assets, 'arm64-v8a'), null);
  assert.equal(downloadUrlFor(partial, 'arm64-v8a', RELEASE_URL), RELEASE_URL);
  assert.equal(
    downloadUrlFor(partial, 'armeabi-v7a', RELEASE_URL),
    `https://github.com/chrisdjobs/alloy/releases/download/${TAG}/alloy-0.2.0-armeabi-v7a.apk`,
  );
});

test('a failed release keeps the release page link', () => {
  assert.equal(downloadUrlFor(null, 'arm64-v8a', RELEASE_URL), RELEASE_URL);
});

test('parseRelease accepts the GitHub payload and ignores non-APK assets', () => {
  const parsed = parseRelease({
    tag_name: TAG,
    assets: [
      { name: 'alloy-0.2.0-arm64-v8a.apk', size: 29_046_092, browser_download_url: 'https://example.com/a.apk' },
      { name: 'latest.json', size: 10, browser_download_url: 'https://example.com/latest.json' },
    ],
  });

  assert.deepEqual(parsed, {
    tag: TAG,
    assets: [
      {
        name: 'alloy-0.2.0-arm64-v8a.apk',
        size: 29_046_092,
        browser_download_url: 'https://example.com/a.apk',
      },
    ],
  });
});

test('parseRelease rejects malformed payloads', () => {
  assert.equal(parseRelease(null), null);
  assert.equal(parseRelease('nope'), null);
  assert.equal(parseRelease({}), null);
  assert.equal(parseRelease({ tag_name: '', assets: [] }), null);
  assert.equal(parseRelease({ tag_name: TAG, assets: 'nope' }), null);
});

test('Android is detected from the platform or the user agent', () => {
  assert.equal(isAndroid('Android', ''), true);
  assert.equal(isAndroid('', 'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36'), true);
  assert.equal(isAndroid('Linux', 'Mozilla/5.0 (X11; Linux x86_64) Firefox/130.0'), false);
  assert.equal(isAndroid('macOS', 'Mozilla/5.0 (Macintosh; Intel Mac OS X 14_5)'), false);
  assert.equal(isAndroid('', ''), false);
});

test('asset sizes are shown in decimal megabytes', () => {
  assert.equal(formatBytes(29_046_092), '29.0 MB');
  assert.equal(formatBytes(27_229_026), '27.2 MB');
  assert.equal(formatBytes(0), '');
  assert.equal(formatBytes(Number.NaN), '');
});
