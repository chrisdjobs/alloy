import type { Dictionary } from './types';

export const en = {
  meta: {
    title: 'Alloy — local, open source music player',
    description:
      'Local music player for Android and Linux. Scan your folders, sort your library and listen without accounts or ads. Open source and free.',
  },
  nav: {
    features: 'Features',
    download: 'Download',
    faq: 'FAQ',
    github: 'GitHub',
    language: 'Language',
  },
  hero: {
    eyebrow: 'Local music player',
    title: 'Local music. Lyrics included. Zero accounts.',
    subtitle:
      'Play your library from your device, with lyrics, an equalizer and share cards. No accounts or ads; internet only for lyrics: LRCLIB when they are missing and translation if you enable it.',
    download: 'Download',
    downloadOptions: 'Download options',
    github: 'View on GitHub',
    mockupLabel: 'App screenshot',
  },
  showcases: [
    {
      id: 'library',
      eyebrow: 'Library',
      title: 'Your whole catalog, found and sorted',
      body:
        'Pick one or more folders and Alloy reads the tags, extracts the covers and stores the catalog in a local database. Search tracks, albums and artists at once and sort the library your way.',
      bullets: [
        'Folder scanning on Android and Linux',
        'Search across tracks, albums and artists',
        'Metadata and cover editor',
      ],
      mockupLabel: 'Library screenshot',
    },
    {
      id: 'playback',
      eyebrow: 'Player',
      title: 'A player that stays out of the way',
      body:
        'Play, pause, seek and queue. Shuffle and three repeat modes. The mini-player stays over the shell and the full screen shows the cover, lyrics, queue and a gradient born from the artwork.',
      bullets: [
        'Mini-player and full now-playing screen',
        'Playback speed and sleep timer',
        'Equalizer with presets and per-band control',
      ],
      mockupLabel: 'Player screenshot',
    },
    {
      id: 'discover',
      eyebrow: 'Discover and share',
      title: 'Your library, new again',
      body:
        'Home gathers recently added tracks, generated mixes and listening statistics. Discover deals your library as a card deck with 30-second previews. And when something clicks, turn it into a card with its segment and lyrics.',
      bullets: [
        'Home with mixes and statistics',
        'Discover with 30-second previews',
        'Share cards with lyrics',
      ],
      mockupLabel: 'Discover screenshot',
    },
  ],
  grid: {
    title: 'Everything you need in a player',
  },
  details: {
    title: 'Small details',
    subtitle: 'Sleep timer, seven sort orders, system ringtone and more.',
    items: [
      {
        title: 'Sleep timer',
        body: 'Stops at the end of the track or whenever you say.',
      },
      {
        title: 'Sorted your way',
        body: 'Seven ways to sort the library: title, date, album, artist and duration.',
      },
      {
        title: 'Metadata editor',
        body: 'Fix the tags or change the cover without leaving the app.',
      },
      {
        title: 'Hide without deleting',
        body: 'A track can leave the library or the statistics without touching the file.',
      },
      {
        title: 'System ringtone',
        body: 'On Android 10 or newer, a track can be your ringtone.',
      },
      {
        title: 'Navigation that adapts',
        body: 'Bottom bar on phones and a sidebar on wide screens.',
      },
      {
        title: 'Pick up where you left off',
        body: 'When the app opens, the queue and the track are still there.',
      },
      {
        title: 'Two languages',
        body: 'English and Spanish, across the whole interface.',
      },
    ],
  },
  download: {
    title: 'Download Alloy',
    subtitle: 'Android and Linux are the first-class platforms. Pick a channel.',
    comingSoon: 'Coming soon',
    channels: {
      apk: { name: 'APK', note: 'Direct install' },
      fdroid: { name: 'F-Droid', note: 'Free app store' },
      playstore: { name: 'Google Play', note: 'Android store' },
    },
    githubCta: 'View the code on GitHub',
    sourceNote:
      'While the download channels are not active, the code and build instructions live on GitHub.',
  },
  faq: {
    title: 'Frequently asked questions',
    items: [
      {
        question: 'Is it free?',
        answer: 'Yes. Alloy is open source and has no purchases, subscriptions or ads.',
      },
      {
        question: 'Does it need internet?',
        answer:
          'Not for listening. The library and playback work offline. Internet is only used for lyrics: when a track has no stored lyrics, the app looks them up on LRCLIB (you can turn this off), and if you enable translation, it sends the lyrics to Google Translate. Found lyrics and translations are cached in your local database.',
      },
      {
        question: 'Is it open source?',
        answer: 'Yes. The code is on GitHub and the license is GPL-3.0.',
      },
      {
        question: 'What permissions does it ask for?',
        answer:
          'Access to the music folders you choose to scan, notification permission for playback controls and internet access for the lyrics features (LRCLIB and translation). Nothing else.',
      },
    ],
  },
  privacy: {
    title: 'Private by design',
    body:
      'No accounts, no telemetry and no tracking. Your library, playlists and history stay on your device. There are only two network connections, and both can be turned off: LRCLIB lyrics search (on by default) and Google Translate translation (off by default).',
    points: [
      'No accounts or sign-up.',
      'No telemetry or ads.',
      'Library and playback offline.',
      'LRCLIB looks up missing lyrics; it can be turned off.',
      'Google Translate only runs if you enable it.',
      'Lyrics and translations are cached on your device.',
    ],
  },
  footer: {
    tagline: 'Local music player for Android and Linux.',
    repo: 'Source code',
    license: 'GPL-3.0 license',
    language: 'Language',
    madeWith: 'Built with Flutter. Android and Linux first.',
  },
  common: {
    openInNewTab: 'Opens in a new tab',
    skipToContent: 'Skip to content',
  },
} satisfies Dictionary;
