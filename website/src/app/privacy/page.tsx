import type { Metadata } from "next";
import Link from "next/link";
import { ArrowLeft, Mail, ShieldCheck } from "lucide-react";
import { GlassCard } from "@/components/GlassCard";
import { SITE } from "@/lib/site-config";

export const metadata: Metadata = {
  title: "Privacy Policy",
  description:
    "How CornerCut handles your data: 100% local on-device storage, zero tracking, zero ads, and full transparency on optional network access.",
};

const SECTIONS = [
  { id: "local-data", label: "1. Data stored locally" },
  { id: "not-collected", label: "2. What we don't collect" },
  { id: "network-access", label: "3. Network access" },
  { id: "permissions", label: "4. Permissions & files" },
  { id: "your-control", label: "5. Control & deletion" },
  { id: "children", label: "6. Children's privacy" },
  { id: "open-source", label: "7. Open source & licenses" },
  { id: "website", label: "8. Website privacy" },
  { id: "changes", label: "9. Changes & contact" },
] as const;

export default function PrivacyPolicyPage() {
  return (
    <div className="px-4 pt-10 pb-24 sm:px-6 sm:pt-14">
      <div className="mx-auto max-w-6xl">
        <div className="mb-8">
          <Link
            href="/"
            className="inline-flex min-h-10 items-center gap-2 rounded-full border border-border-strong bg-surface/75 px-4 text-[13px] font-bold text-ink-muted transition-colors hover:border-[#6fe2c2]/45 hover:text-ink"
          >
            <ArrowLeft className="h-3.5 w-3.5" aria-hidden="true" />
            <span>Back to CornerCut</span>
          </Link>
        </div>

        <div className="grid gap-10 lg:grid-cols-[240px_1fr] lg:items-start">
          {/* Desktop sticky table of contents */}
          <aside className="hidden lg:sticky lg:top-24 lg:block">
            <GlassCard className="p-4">
              <p className="mb-3 font-mono text-[11px] font-semibold tracking-[0.1em] text-mint uppercase">
                On this page
              </p>
              <nav aria-label="Privacy policy sections" className="space-y-1">
                {SECTIONS.map((s) => (
                  <a
                    key={s.id}
                    href={`#${s.id}`}
                    className="block rounded-lg px-2.5 py-1.5 text-[13px] font-semibold text-ink-muted transition-colors hover:bg-surface-raised hover:text-ink"
                  >
                    {s.label}
                  </a>
                ))}
              </nav>
            </GlassCard>
          </aside>

          {/* Main policy prose */}
          <article className="policy-prose max-w-3xl space-y-8">
            <header className="space-y-4">
              <div className="inline-flex items-center gap-2 rounded-full border border-[#6fe2c2]/35 bg-[#0e2a22]/80 px-3 py-1 font-mono text-[11px] font-semibold tracking-[0.08em] text-mint uppercase">
                <ShieldCheck className="h-3.5 w-3.5" aria-hidden="true" />
                <span>Effective {SITE.effectiveDate} · v{SITE.appVersion}</span>
              </div>
              <h1 className="text-[38px] font-extrabold leading-tight tracking-[-0.03em] text-ink sm:text-[48px]">
                Privacy Policy
              </h1>
              <p className="text-[16px] leading-relaxed text-ink-muted">
                CornerCut is designed from the ground up as an offline-first
                speedcubing timer. This policy explains exactly what the Android
                app and this website do with your data — in plain English.
              </p>
            </header>

            <GlassCard tone="mint" emphasized blur topBottomGlow className="p-6">
              <p className="font-mono text-[11px] font-semibold tracking-[0.1em] text-mint uppercase">
                TL;DR
              </p>
              <p className="mt-2 text-[16px] font-bold leading-relaxed text-ink">
                Your solves never leave your device. CornerCut has no accounts,
                no cloud database, no ads, no analytics, and no tracking SDKs.
                Its only automatic internet call is a read-only check of a
                static update manifest hosted on GitHub.
              </p>
            </GlassCard>

            <section id="local-data" className="space-y-3">
              <h2 className="text-[22px] font-extrabold tracking-[-0.02em] text-ink">
                1. Data stored locally on your device
              </h2>
              <p className="text-[15px] leading-relaxed text-ink-muted">
                All app data is stored strictly inside a local SQLite database
                managed by Drift on your Android device (and local app storage
                for images you choose). This includes:
              </p>
              <ul className="list-disc space-y-2 pl-5 text-[15px] leading-relaxed text-ink-muted">
                <li>
                  Solve times, penalties (<code>OK</code>, <code>+2</code>,{" "}
                  <code>DNF</code>), timestamps, WCA event IDs, scrambles, and
                  optional notes you write.
                </li>
                <li>
                  Your selected event preferences, inspection setting, PB focus
                  target, daily streak state, and onboarding completion status.
                </li>
                <li>
                  The display name, local{" "}
                  <code className="font-mono text-[13px] text-ink">@username</code>,
                  avatar image, and cover banner you choose inside onboarding or
                  Profile.
                </li>
                <li>
                  Algorithm learning progress (<em>Not started</em>,{" "}
                  <em>Learning</em>, <em>Mastered</em>), notes, and custom CFOP
                  algorithms.
                </li>
                <li>
                  The latest cached copy of the update/announcement manifest (
                  <code className="font-mono text-[13px] text-ink">meta.json</code>
                  ), its last fetch timestamp, and IDs of announcements you
                  dismissed.
                </li>
              </ul>
            </section>

            <section id="not-collected" className="space-y-3">
              <h2 className="text-[22px] font-extrabold tracking-[-0.02em] text-ink">
                2. Data we do not collect
              </h2>
              <p className="text-[15px] leading-relaxed text-ink-muted">
                CornerCut does <strong className="text-ink">not</strong> collect,
                sell, rent, or transmit:
              </p>
              <ul className="list-disc space-y-2 pl-5 text-[15px] leading-relaxed text-ink-muted">
                <li>Your solve times, scrambles, notes, or custom algorithms.</li>
                <li>Your name, username, profile photo, or cover banner.</li>
                <li>Advertising IDs, device fingerprints, or location data.</li>
                <li>
                  Analytics, telemetry, session recordings, or third-party crash
                  reports.
                </li>
              </ul>
              <p className="text-[15px] leading-relaxed text-ink-muted">
                There are no user accounts, login servers, or cloud sync
                services in this version of CornerCut.
              </p>
            </section>

            <section id="network-access" className="space-y-3">
              <h2 className="text-[22px] font-extrabold tracking-[-0.02em] text-ink">
                3. Network access (<code className="font-mono text-[18px] text-mint">INTERNET</code> permission)
              </h2>
              <p className="text-[15px] leading-relaxed text-ink-muted">
                CornerCut requests Android&apos;s{" "}
                <code className="font-mono text-[13px] text-ink">
                  android.permission.INTERNET
                </code>{" "}
                permission solely for two lightweight features:
              </p>
              <div className="space-y-3">
                <GlassCard className="p-5">
                  <h3 className="text-[15px] font-extrabold text-ink">
                    a) Static update &amp; announcement check (automatic)
                  </h3>
                  <p className="mt-1.5 text-[14px] leading-relaxed text-ink-muted">
                    At most once every 6 hours (or when you tap refresh in the
                    updates sheet), CornerCut makes a read-only HTTPS GET
                    request to:
                  </p>
                  <p className="mt-2 break-all rounded-xl border border-border-strong bg-[#0b0c0f]/80 px-3 py-2 font-mono text-[12px] text-mint">
                    {SITE.metaUrl}
                  </p>
                  <p className="mt-2 text-[14px] leading-relaxed text-ink-muted">
                    The request has a 4-second timeout and 64 KB response cap
                    and sends <strong className="text-ink">no</strong> user
                    identifiers or solve data. As with any HTTPS request, GitHub
                    (the host) receives standard network metadata such as your IP
                    address and User-Agent under GitHub&apos;s Privacy Statement.
                    CornerCut works fully offline if this request fails.
                  </p>
                </GlassCard>

                <GlassCard className="p-5">
                  <h3 className="text-[15px] font-extrabold text-ink">
                    b) Opening external links (user-initiated)
                  </h3>
                  <p className="mt-1.5 text-[14px] leading-relaxed text-ink-muted">
                    When you tap a link inside the Updates sheet (for example,
                    to view a GitHub Release), Android opens that HTTPS link in
                    your device&apos;s browser.
                  </p>
                </GlassCard>
              </div>
            </section>

            <section id="permissions" className="space-y-3">
              <h2 className="text-[22px] font-extrabold tracking-[-0.02em] text-ink">
                4. Device permissions &amp; files
              </h2>
              <ul className="list-disc space-y-2 pl-5 text-[15px] leading-relaxed text-ink-muted">
                <li>
                  <strong className="text-ink">
                    Photos &amp; media (user-selected):
                  </strong>{" "}
                  Used via Android&apos;s picker when you choose a custom avatar
                  or cover banner. Selected images are copied locally inside the
                  app and never uploaded.
                </li>
                <li>
                  <strong className="text-ink">
                    Files &amp; share sheet (user-initiated):
                  </strong>{" "}
                  Used when you import solve exports (CornerCut JSON, csTimer,
                  CubeDesk, Twisty Timer, CSV) or save/share your own local
                  backups.
                </li>
                <li>
                  <strong className="text-ink">Keep screen awake:</strong>{" "}
                  Prevents the display from dimming while you are actively
                  timing or inspecting.
                </li>
              </ul>
              <p className="text-[15px] leading-relaxed text-ink-muted">
                CornerCut does not request camera, microphone, contacts, SMS, or
                location permissions.
              </p>
            </section>

            <section id="your-control" className="space-y-3">
              <h2 className="text-[22px] font-extrabold tracking-[-0.02em] text-ink">
                5. Your control &amp; data deletion
              </h2>
              <p className="text-[15px] leading-relaxed text-ink-muted">
                Because everything is stored on your device, you have full
                ownership at all times:
              </p>
              <ul className="list-disc space-y-2 pl-5 text-[15px] leading-relaxed text-ink-muted">
                <li>
                  <strong className="text-ink">No automatic OS backups:</strong>{" "}
                  Android Auto Backup (cloud backup) and device-to-device
                  transfer are both disabled in the app manifest so your solves,
                  notes, and Learn data are not copied silently to Google Drive
                  or another device.
                </li>
                <li>
                  <strong className="text-ink">Export:</strong> Save manual
                  backups anytime from{" "}
                  <span className="text-ink">
                    Profile → Settings → Export solves
                  </span>
                  . CornerCut JSON v2 backups can include solves, Learn
                  progress, custom algorithms, and your display name /{" "}
                  <code className="font-mono text-[13px] text-ink">@handle</code>{" "}
                  (avatar and banner image files are never included).
                </li>
                <li>
                  <strong className="text-ink">Delete solves:</strong> Delete
                  individual solves or bulk-select solves in History.
                </li>
                <li>
                  <strong className="text-ink">Delete everything:</strong> Clear
                  CornerCut&apos;s app storage in Android Settings or uninstall
                  the app to permanently erase all local data. (Any backup files
                  you manually saved outside the app stay until you delete
                  them.)
                </li>
              </ul>
            </section>

            <section id="children" className="space-y-3">
              <h2 className="text-[22px] font-extrabold tracking-[-0.02em] text-ink">
                6. Children&apos;s privacy
              </h2>
              <p className="text-[15px] leading-relaxed text-ink-muted">
                CornerCut does not collect personal information from anyone,
                including children under the age of 13. All information entered
                into the app stays locally on the user&apos;s device.
              </p>
            </section>

            <section id="open-source" className="space-y-3">
              <h2 className="text-[22px] font-extrabold tracking-[-0.02em] text-ink">
                7. Open source &amp; third-party notices
              </h2>
              <p className="text-[15px] leading-relaxed text-ink-muted">
                CornerCut is licensed under the GNU General Public License v3.0
                (GPL-3.0). Full source code and third-party dependency notices —
                including{" "}
                <strong className="text-ink">TNoodle-lib</strong> (GPL-3.0),
                bundled OFL fonts (Nunito, JetBrains Mono), and Flutter/Dart
                packages — are published openly in{" "}
                <a
                  href={SITE.noticesUrl}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="text-mint underline decoration-[#6fe2c2]/45 underline-offset-2 hover:text-ink"
                >
                  THIRD_PARTY_NOTICES.md
                </a>
                .
              </p>
            </section>

            <section id="website" className="space-y-3">
              <h2 className="text-[22px] font-extrabold tracking-[-0.02em] text-ink">
                8. Website privacy
              </h2>
              <p className="text-[15px] leading-relaxed text-ink-muted">
                This website is a static site hosted on GitHub Pages. It uses
                self-hosted fonts, sets no cookies, runs no analytics or ads,
                and makes no tracking requests. When you load the landing page,
                your browser makes a read-only request to GitHub&apos;s public
                Releases API solely to display the latest APK version, file
                size, and direct download URL.
              </p>
            </section>

            <section id="changes" className="space-y-4">
              <h2 className="text-[22px] font-extrabold tracking-[-0.02em] text-ink">
                9. Changes &amp; contact
              </h2>
              <p className="text-[15px] leading-relaxed text-ink-muted">
                If future versions introduce optional online features (such as
                cloud sync, accounts, or duels), this Privacy Policy will be
                updated clearly before those features ship, and you will be
                notified via the in-app updates sheet.
              </p>
              <GlassCard className="flex flex-col gap-3 p-5 sm:flex-row sm:items-center sm:justify-between">
                <div>
                  <p className="text-[14px] font-extrabold text-ink">
                    Questions about privacy?
                  </p>
                  <p className="text-[13px] text-ink-muted">
                    Reach out by email or open an issue on GitHub.
                  </p>
                </div>
                <div className="flex flex-wrap gap-2.5">
                  <a
                    href={`mailto:${SITE.contactEmail}`}
                    className="btn-glass-secondary inline-flex min-h-10 items-center gap-2 rounded-xl px-4 text-[13px] font-bold text-mint"
                  >
                    <Mail className="h-4 w-4" aria-hidden="true" />
                    <span>{SITE.contactEmail}</span>
                  </a>
                  <a
                    href={SITE.issuesUrl}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="btn-glass-secondary inline-flex min-h-10 items-center gap-2 rounded-xl px-4 text-[13px] font-bold"
                  >
                    <span>GitHub Issues</span>
                  </a>
                </div>
              </GlassCard>
            </section>
          </article>
        </div>
      </div>
    </div>
  );
}
