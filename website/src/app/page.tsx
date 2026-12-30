import Link from "next/link";
import {
  BookOpen,
  Database,
  Gauge,
  Grid3x3,
  Lock,
  ShieldCheck,
  Timer,
} from "lucide-react";
import { DownloadButton } from "@/components/DownloadButton";
import { GlassCard, type GlassTone } from "@/components/GlassCard";
import { ScreenshotGallery } from "@/components/ScreenshotGallery";
import { SITE, WCA_EVENTS, assetPath } from "@/lib/site-config";

interface FeatureItem {
  title: string;
  eyebrow: string;
  description: string;
  tone: GlassTone;
  icon: typeof Timer;
  span?: string;
}

const FEATURES: FeatureItem[] = [
  {
    eyebrow: "Timing Engine",
    title: "Sacred full-screen timer",
    description:
      "Touch and hold anywhere for 300 ms to arm, release to start, tap anywhere to stop. Built with multi-finger tracking, edge-gesture safety, toggleable 15 s WCA inspection with 8 s / 12 s alerts, and Back protection mid-solve.",
    tone: "mint",
    icon: Timer,
    span: "md:col-span-2",
  },
  {
    eyebrow: "Official Scrambles",
    title: "TNoodle 0.20.0 offline",
    description:
      "Runs off the main thread on Android with lookahead queues, pure-Dart 2D cube nets for 3×3-based events, SVG diagrams for every other puzzle, and formatted 7-line Megaminx scrambles.",
    tone: "neutral",
    icon: Grid3x3,
  },
  {
    eyebrow: "CFOP Library",
    title: "119 verified algorithms",
    description:
      "Drill PLL (21), OLL (57), and F2L (41) completely offline with procedural diagrams, permutation arrows, custom algorithms, syntax checks, and solve-state mismatch warnings. ZBLL coming soon.",
    tone: "amber",
    icon: BookOpen,
  },
  {
    eyebrow: "120 Hz Architecture",
    title: "Engineered for 15,000+ solves",
    description:
      "Zero-allocation Int32List stats loops, cached active summaries, flattened lazy sliver history, and exact integer millisecond storage with centisecond half-up rounding.",
    tone: "neutral",
    icon: Gauge,
  },
  {
    eyebrow: "Data Portability",
    title: "Bring your history with you",
    description:
      "Import and export across CornerCut JSON, csTimer, CubeDesk, Twisty Timer, and CSV. Export single events or everything into timestamped local backups.",
    tone: "neutral",
    icon: Database,
  },
  {
    eyebrow: "Privacy First",
    title: "Zero noise. Zero tracking.",
    description:
      "No account walls, no ads, no analytics, and no telemetry SDKs. Your solves, notes, and custom algorithms live strictly inside an on-device SQLite database.",
    tone: "coral",
    icon: Lock,
    span: "md:col-span-2",
  },
];

export default function HomePage() {
  return (
    <div className="px-4 pb-24 sm:px-6">
      {/* Hero */}
      <section className="mx-auto grid max-w-6xl items-center gap-12 pt-12 pb-16 lg:grid-cols-[1.1fr_0.9fr] lg:pt-20 lg:pb-24">
        <div className="flex flex-col items-start gap-7">
          <div className="inline-flex flex-wrap items-center gap-2 rounded-full border border-[#6fe2c2]/35 bg-[#0e2a22]/75 px-3.5 py-1.5 font-mono text-[11px] font-semibold tracking-[0.08em] text-mint uppercase">
            <span className="h-1.5 w-1.5 rounded-full bg-mint" />
            <span>Android · Offline-First · Open Source</span>
          </div>

          <div className="space-y-4">
            <h1 className="text-[44px] font-extrabold leading-[1.02] tracking-[-0.035em] text-ink sm:text-[60px]">
              Pure timing.
              <br />
              <span className="text-mint">Zero noise.</span>
            </h1>
            <p className="max-w-xl text-[17px] leading-relaxed text-ink-muted sm:text-[18px]">
              A precision multi-event WCA speedcubing chronometer crafted with
              smoked-obsidian glass, official TNoodle scrambles, 119 verified
              CFOP algorithms, and 120 Hz performance built for massive solve
              histories.
            </p>
          </div>

          <DownloadButton variant="hero" />

          <div className="grid w-full max-w-lg grid-cols-3 gap-3 pt-2">
            <GlassCard className="p-3.5">
              <p className="font-mono text-[22px] font-semibold leading-none text-mint tabular-nums">
                16
              </p>
              <p className="mt-1.5 font-mono text-[11px] tracking-[0.04em] text-ink-muted uppercase">
                WCA Events
              </p>
            </GlassCard>
            <GlassCard className="p-3.5">
              <p className="font-mono text-[22px] font-semibold leading-none text-ink tabular-nums">
                119
              </p>
              <p className="mt-1.5 font-mono text-[11px] tracking-[0.04em] text-ink-muted uppercase">
                CFOP Cases
              </p>
            </GlassCard>
            <GlassCard className="p-3.5">
              <p className="font-mono text-[22px] font-semibold leading-none text-ink tabular-nums">
                120Hz
              </p>
              <p className="mt-1.5 font-mono text-[11px] tracking-[0.04em] text-ink-muted uppercase">
                15k+ Solves
              </p>
            </GlassCard>
          </div>
        </div>

        {/* Hero visual stage */}
        <div className="relative mx-auto w-full max-w-[380px] lg:max-w-[400px]">
          <div
            aria-hidden="true"
            className="absolute -inset-6 rounded-[40px] blur-3xl"
            style={{
              background:
                "radial-gradient(circle at 50% 45%, rgba(0, 229, 160, 0.22) 0%, rgba(14, 42, 34, 0.14) 45%, rgba(11, 12, 15, 0) 75%)",
            }}
          />
          <GlassCard
            tone="mint"
            emphasized
            blur
            topBottomGlow
            className="rounded-[28px] p-2"
          >
            <img
              src={assetPath("/assets/shots/01-hero-timer.webp")}
              alt="CornerCut timer screen with official WCA TNoodle scramble and 2D cube net"
              width={1080}
              height={1920}
              className="w-full rounded-[22px] object-cover"
            />
          </GlassCard>
        </div>
      </section>

      {/* Feature graphic editorial banner */}
      <section className="mx-auto max-w-6xl pb-20">
        <GlassCard className="rounded-3xl p-2">
          <img
            src={assetPath("/assets/feature-graphic.webp")}
            alt="CornerCut — Precision Speedcubing Chronometer"
            width={2048}
            height={1000}
            className="w-full rounded-2xl object-cover"
          />
        </GlassCard>
      </section>

      {/* Features Bento */}
      <section id="features" className="mx-auto max-w-6xl scroll-mt-24 py-12">
        <div className="mb-10 max-w-2xl space-y-3">
          <p className="font-mono text-[12px] font-semibold tracking-[0.12em] text-mint uppercase">
            Built like a chronometer
          </p>
          <h2 className="text-[32px] font-extrabold leading-tight tracking-[-0.03em] text-ink sm:text-[40px]">
            Everything serious cubers need. Nothing in the way.
          </h2>
        </div>

        <div className="grid grid-cols-1 gap-4 md:grid-cols-3">
          {FEATURES.map((feature) => {
            const Icon = feature.icon;
            const iconWrap =
              feature.tone === "mint"
                ? "border-[#6fe2c2]/40 bg-[#0e2a22] text-mint"
                : feature.tone === "coral"
                  ? "border-[#ff7d93]/40 bg-[#2b141a] text-coral"
                  : feature.tone === "amber"
                    ? "border-[#ffa861]/40 bg-[#2a1d13] text-streak"
                    : "border-border-strong bg-surface-raised text-ink";

            return (
              <GlassCard
                key={feature.title}
                tone={feature.tone}
                blur={feature.tone !== "neutral"}
                mintBottomRim={feature.tone === "mint"}
                className={`p-6 ${feature.span ?? ""}`}
              >
                <div className="flex h-full flex-col gap-4">
                  <div className="flex items-center justify-between">
                    <span
                      className={`inline-flex h-11 w-11 items-center justify-center rounded-xl border ${iconWrap}`}
                    >
                      <Icon className="h-5 w-5" aria-hidden="true" />
                    </span>
                    <span className="font-mono text-[11px] font-semibold tracking-[0.08em] text-ink-tertiary uppercase">
                      {feature.eyebrow}
                    </span>
                  </div>
                  <div className="space-y-2">
                    <h3 className="text-[20px] font-extrabold tracking-[-0.02em] text-ink">
                      {feature.title}
                    </h3>
                    <p className="text-[14.5px] leading-relaxed text-ink-muted">
                      {feature.description}
                    </p>
                  </div>
                  {feature.eyebrow === "Privacy First" ? (
                    <div className="mt-auto pt-1">
                      <Link
                        href="/privacy/"
                        className="inline-flex items-center gap-1.5 text-[13px] font-bold text-coral hover:underline"
                      >
                        <ShieldCheck className="h-4 w-4" aria-hidden="true" />
                        <span>Read the Privacy Policy</span>
                      </Link>
                    </div>
                  ) : null}
                </div>
              </GlassCard>
            );
          })}
        </div>
      </section>

      {/* Supported WCA Events */}
      <section id="events" className="mx-auto max-w-6xl scroll-mt-24 py-12">
        <GlassCard className="p-6 sm:p-8">
          <div className="flex flex-col gap-6 lg:flex-row lg:items-center lg:justify-between">
            <div className="max-w-md space-y-2">
              <p className="font-mono text-[12px] font-semibold tracking-[0.12em] text-mint uppercase">
                Multi-Event Support
              </p>
              <h2 className="text-[26px] font-extrabold tracking-[-0.025em] text-ink sm:text-[30px]">
                16 official WCA events ready offline.
              </h2>
              <p className="text-[14px] leading-relaxed text-ink-muted">
                Switch puzzles directly on Timer, History, Bests, or Profile.
                Every event tracks independent records while contributing to one
                unified daily streak.
              </p>
            </div>

            <div className="grid grid-cols-4 gap-2 sm:grid-cols-8 lg:max-w-xl">
              {WCA_EVENTS.map((event) => (
                <span
                  key={event}
                  className="inline-flex min-h-10 items-center justify-center rounded-xl border border-border-strong bg-surface-raised/85 px-2.5 text-center font-mono text-[12px] font-semibold text-ink"
                >
                  {event}
                </span>
              ))}
            </div>
          </div>
        </GlassCard>
      </section>

      {/* Screenshot Showcase */}
      <section id="gallery" className="mx-auto max-w-6xl scroll-mt-24 py-12">
        <div className="mb-10 flex flex-col gap-3 sm:flex-row sm:items-end sm:justify-between">
          <div className="max-w-xl space-y-3">
            <p className="font-mono text-[12px] font-semibold tracking-[0.12em] text-mint uppercase">
              Inside the app
            </p>
            <h2 className="text-[32px] font-extrabold leading-tight tracking-[-0.03em] text-ink sm:text-[40px]">
              Smoked obsidian. Zero clutter.
            </h2>
          </div>
          <p className="font-mono text-[12px] text-ink-tertiary">
            Tap any screenshot to inspect full resolution
          </p>
        </div>

        <ScreenshotGallery />
      </section>

      {/* Download & Install Notes */}
      <section id="download" className="mx-auto max-w-6xl scroll-mt-24 pt-12">
        <GlassCard
          tone="mint"
          emphasized
          blur
          topBottomGlow
          className="rounded-3xl p-7 sm:p-10"
        >
          <div className="grid gap-10 lg:grid-cols-[1.15fr_0.85fr] lg:items-center">
            <div className="space-y-6">
              <div className="space-y-3">
                <p className="font-mono text-[12px] font-semibold tracking-[0.12em] text-mint uppercase">
                  Direct Download · GitHub Releases
                </p>
                <h2 className="text-[32px] font-extrabold leading-tight tracking-[-0.03em] text-ink sm:text-[40px]">
                  Install CornerCut on Android.
                </h2>
                <p className="max-w-xl text-[15px] leading-relaxed text-ink-muted">
                  Always pulls the latest signed APK straight from{" "}
                  <a
                    href={SITE.releasesLatestUrl}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="text-ink underline decoration-[#6fe2c2]/50 underline-offset-2 hover:text-mint"
                  >
                    GitHub Releases
                  </a>
                  . Built and tested automatically via GitHub Actions under
                  GPL-3.0.
                </p>
              </div>

              <DownloadButton variant="card" />
            </div>

            <div className="rounded-2xl border border-[#6fe2c2]/25 bg-[#0b0c0f]/60 p-5">
              <h3 className="font-mono text-[12px] font-semibold tracking-[0.08em] text-mint uppercase">
                Install &amp; Upgrade Notes
              </h3>
              <ol className="mt-3.5 space-y-2.5 text-[13.5px] leading-relaxed text-ink-muted">
                <li>
                  <span className="font-mono text-ink">01.</span> Download the
                  latest <code className="font-mono text-ink">CornerCut-*.apk</code>{" "}
                  file above and allow installs from your browser when Android
                  prompts.
                </li>
                <li>
                  <span className="font-mono text-ink">02.</span> Upgrading from
                  an older unsigned/debug build? Export your solves first (
                  <span className="text-ink">
                    Profile → Settings → Export solves
                  </span>
                  ), uninstall the old app, install the signed APK, and import
                  your backup.
                </li>
                <li>
                  <span className="font-mono text-ink">03.</span> Future signed
                  releases update cleanly in place without losing your solves.
                </li>
              </ol>
            </div>
          </div>
        </GlassCard>
      </section>
    </div>
  );
}
