"use client";

import { useEffect, useState } from "react";
import { ArrowUpRight, Download, ShieldCheck } from "lucide-react";
import {
  FALLBACK_RELEASE,
  type LatestReleaseInfo,
  fetchLatestRelease,
  formatBytes,
  formatReleaseDate,
} from "@/lib/release";
import { SITE } from "@/lib/site-config";

interface DownloadButtonProps {
  variant?: "hero" | "card";
}

export function useLatestRelease() {
  const [release, setRelease] = useState<LatestReleaseInfo>(FALLBACK_RELEASE);

  useEffect(() => {
    const controller = new AbortController();
    const timer = window.setTimeout(() => controller.abort(), 5000);

    fetchLatestRelease(controller.signal)
      .then((info) => {
        setRelease(info);
      })
      .catch(() => {
        // Silently keep fallback pointing to /releases/latest
      })
      .finally(() => {
        window.clearTimeout(timer);
      });

    return () => {
      window.clearTimeout(timer);
      controller.abort();
    };
  }, []);

  return release;
}

export function DownloadButton({ variant = "hero" }: DownloadButtonProps) {
  const release = useLatestRelease();
  const sizeLabel = formatBytes(release.sizeBytes);
  const dateLabel = formatReleaseDate(release.publishedAt);

  if (variant === "card") {
    return (
      <div className="flex flex-col gap-4">
        <div className="flex flex-wrap items-center gap-2 font-mono text-[12px]">
          <span className="inline-flex items-center gap-1.5 rounded-full border border-[#6fe2c2]/45 bg-[#0e2a22]/90 px-2.5 py-1 font-semibold text-mint tabular-nums">
            <span className="h-1.5 w-1.5 rounded-full bg-mint" />
            {release.tagName}
          </span>
          {sizeLabel ? (
            <span className="rounded-full border border-border-strong bg-surface-raised/80 px-2.5 py-1 text-ink-muted tabular-nums">
              {sizeLabel}
            </span>
          ) : null}
          {dateLabel ? (
            <span className="rounded-full border border-border-strong bg-surface-raised/80 px-2.5 py-1 text-ink-muted">
              {dateLabel}
            </span>
          ) : null}
          <span className="inline-flex items-center gap-1 rounded-full border border-border-strong bg-surface-raised/80 px-2.5 py-1 text-ink-muted">
            <ShieldCheck className="h-3.5 w-3.5 text-mint" aria-hidden="true" />
            Signed APK
          </span>
        </div>

        <div className="flex flex-wrap items-center gap-3">
          <a
            href={release.downloadUrl}
            className="btn-mint-primary inline-flex min-h-14 items-center justify-center gap-2.5 rounded-2xl px-7 text-[15px] font-extrabold tracking-[-0.01em]"
          >
            <Download className="h-4.5 w-4.5" aria-hidden="true" />
            <span>Download {release.apkName ?? `CornerCut-${release.tagName}.apk`}</span>
          </a>

          <a
            href={release.releaseUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="btn-glass-secondary inline-flex min-h-14 items-center justify-center gap-2 rounded-2xl px-5 text-[14px] font-bold"
          >
            <span>Release notes</span>
            <ArrowUpRight className="h-4 w-4 text-ink-muted" aria-hidden="true" />
          </a>
        </div>
      </div>
    );
  }

  return (
    <div className="flex flex-col items-start gap-3">
      <div className="flex flex-wrap items-center gap-3">
        <a
          href={release.downloadUrl}
          className="btn-mint-primary inline-flex min-h-14 items-center justify-center gap-2.5 rounded-2xl px-7 text-[15px] font-extrabold tracking-[-0.01em]"
        >
          <Download className="h-4.5 w-4.5" aria-hidden="true" />
          <span>Install Latest APK</span>
          <span className="rounded-lg bg-[#0b0c0f]/15 px-2 py-0.5 font-mono text-[12px] font-semibold tabular-nums">
            {release.tagName}
          </span>
        </a>

        <a
          href={SITE.repoUrl}
          target="_blank"
          rel="noopener noreferrer"
          className="btn-glass-secondary inline-flex min-h-14 items-center justify-center gap-2 rounded-2xl px-6 text-[14px] font-bold"
        >
          <span>View Source</span>
          <ArrowUpRight className="h-4 w-4 text-ink-muted" aria-hidden="true" />
        </a>
      </div>

      <p className="font-mono text-[12px] text-ink-tertiary tabular-nums">
        Android APK · Signed release
        {sizeLabel ? ` · ${sizeLabel}` : ""}
        {dateLabel ? ` · ${dateLabel}` : ""}
        {" · "}
        <a
          href={SITE.releasesLatestUrl}
          target="_blank"
          rel="noopener noreferrer"
          className="text-ink-muted underline decoration-border-strong underline-offset-2 hover:text-ink"
        >
          GitHub Releases
        </a>
      </p>
    </div>
  );
}
