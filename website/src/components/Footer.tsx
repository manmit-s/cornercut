import Link from "next/link";
import { SITE, assetPath } from "@/lib/site-config";

export function Footer() {
  const year = new Date().getFullYear();

  return (
    <footer className="border-t border-border/70 px-4 py-12 sm:px-6">
      <div className="mx-auto flex max-w-6xl flex-col gap-8 md:flex-row md:items-start md:justify-between">
        <div className="max-w-sm space-y-3">
          <div className="flex items-center gap-2.5">
            <img
              src={assetPath("/assets/icon.png")}
              alt="CornerCut logo"
              width={28}
              height={28}
              className="h-7 w-7 rounded-lg"
            />
            <span className="text-[17px] font-extrabold tracking-[-0.02em] text-ink">
              {SITE.name}
            </span>
          </div>
          <p className="text-[14px] leading-relaxed text-ink-muted">
            Offline-first, multi-event WCA speedcubing timer for Android. Built
            for focus, speed, and full local data ownership.
          </p>
          <p className="font-mono text-[12px] text-ink-tertiary">
            © {year} Manmit Samal · GPL-3.0
          </p>
        </div>

        <div className="grid grid-cols-2 gap-x-12 gap-y-2.5 text-[14px] font-semibold text-ink-muted sm:grid-cols-3">
          <Link href="/#features" className="hover:text-ink">
            Features
          </Link>
          <Link href="/privacy/" className="hover:text-ink">
            Privacy Policy
          </Link>
          <a
            href={SITE.repoUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="hover:text-ink"
          >
            GitHub Repo
          </a>
          <Link href="/#gallery" className="hover:text-ink">
            Screenshots
          </Link>
          <a
            href={SITE.releasesAllUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="hover:text-ink"
          >
            All Releases
          </a>
          <a
            href={SITE.noticesUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="hover:text-ink"
          >
            Third-Party Notices
          </a>
          <Link href="/#download" className="hover:text-ink">
            Download APK
          </Link>
          <a
            href={SITE.issuesUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="hover:text-ink"
          >
            Report an Issue
          </a>
          <a
            href={SITE.licenseUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="hover:text-ink"
          >
            GPL-3.0 License
          </a>
        </div>
      </div>

      <div className="mx-auto mt-8 max-w-6xl border-t border-border/50 pt-6 text-[12px] leading-relaxed text-ink-tertiary">
        CornerCut is an independent open-source project and is not affiliated
        with, endorsed by, or sponsored by the World Cube Association (WCA).
        Official scrambles are powered by{" "}
        <a
          href="https://github.com/thewca/tnoodle-lib"
          target="_blank"
          rel="noopener noreferrer"
          className="text-ink-muted underline decoration-border-strong underline-offset-2 hover:text-ink"
        >
          TNoodle-lib
        </a>{" "}
        (GPL-3.0).
      </div>
    </footer>
  );
}
