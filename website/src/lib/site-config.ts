export const SITE = {
  name: "CornerCut",
  tagline: "Pure timing. Zero noise.",
  description:
    "An offline-first, multi-event WCA speedcubing timer for Android with official TNoodle scrambles, a smoked-obsidian glass interface, 120 Hz performance, and 119 verified CFOP algorithms.",
  siteUrl: "https://manmit-s.github.io/cornercut",
  repoOwner: "manmit-s",
  repoName: "cornercut",
  repoUrl: "https://github.com/manmit-s/cornercut",
  releasesLatestUrl: "https://github.com/manmit-s/cornercut/releases/latest",
  releasesAllUrl: "https://github.com/manmit-s/cornercut/releases",
  issuesUrl: "https://github.com/manmit-s/cornercut/issues",
  licenseUrl: "https://github.com/manmit-s/cornercut/blob/main/LICENSE",
  noticesUrl:
    "https://github.com/manmit-s/cornercut/blob/main/THIRD_PARTY_NOTICES.md",
  metaUrl:
    "https://raw.githubusercontent.com/manmit-s/cornercut/main/docs/meta.json",
  contactEmail: "work.manmit.samal@zohomail.in",
  appVersion: "1.0.0",
  effectiveDate: "December 30, 2026",
} as const;

export const BASE_PATH = process.env.NEXT_PUBLIC_BASE_PATH ?? "";

export function assetPath(path: string): string {
  const normalized = path.startsWith("/") ? path : `/${path}`;
  return `${BASE_PATH}${normalized}`;
}

export const WCA_EVENTS = [
  "3×3",
  "2×2",
  "4×4",
  "5×5",
  "3×3 OH",
  "Pyraminx",
  "Skewb",
  "Megaminx",
  "Square-1",
  "Clock",
  "6×6",
  "7×7",
  "3BLD",
  "4BLD",
  "5BLD",
  "FMC",
] as const;

export interface StoreShot {
  id: string;
  src: string;
  title: string;
  label: string;
  caption: string;
}

export const STORE_SHOTS: StoreShot[] = [
  {
    id: "timer",
    src: "/assets/shots/01-hero-timer.webp",
    title: "Pure timing. Zero noise.",
    label: "Timer",
    caption:
      "Zero-pad full-screen timing with official WCA TNoodle scrambles, 2D net, and instant inline results.",
  },
  {
    id: "home",
    src: "/assets/shots/02-daily-focus.webp",
    title: "Built to beat yesterday.",
    label: "Daily Focus",
    caption:
      "Living daily targets, unified streak momentum, and one-tap entry into your next solve.",
  },
  {
    id: "pb",
    src: "/assets/shots/03-personal-best.webp",
    title: "Personal bests, celebrated.",
    label: "Results",
    caption:
      "Instant PB callouts, signed Ao5 deltas, frosted penalty controls, and live telemetry dock.",
  },
  {
    id: "history",
    src: "/assets/shots/04-history-trends.webp",
    title: "Every solve, charted.",
    label: "History",
    caption:
      "Lazy 120 Hz history built for 15,000+ solves with trend sparklines, search, and smart filters.",
  },
  {
    id: "bests",
    src: "/assets/shots/05-records-barriers.webp",
    title: "Track every breakthrough.",
    label: "Bests",
    caption:
      "Sub-X milestones, inspectable average windows, time distribution histogram, and consistency stats.",
  },
  {
    id: "profile",
    src: "/assets/shots/06-profile-settings.webp",
    title: "Yours, locally owned.",
    label: "Profile",
    caption:
      "Custom profile banner, inspection toggle, PB target selector, and multi-format import/export.",
  },
];
