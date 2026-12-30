"use client";

import { useEffect, useState } from "react";
import { ChevronLeft, ChevronRight, Maximize2, X } from "lucide-react";
import { STORE_SHOTS, assetPath } from "@/lib/site-config";

export function ScreenshotGallery() {
  const [selectedIndex, setSelectedIndex] = useState<number | null>(null);

  useEffect(() => {
    if (selectedIndex === null) return;

    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") {
        setSelectedIndex(null);
      } else if (event.key === "ArrowRight") {
        setSelectedIndex((prev) =>
          prev === null ? null : (prev + 1) % STORE_SHOTS.length,
        );
      } else if (event.key === "ArrowLeft") {
        setSelectedIndex((prev) =>
          prev === null
            ? null
            : (prev - 1 + STORE_SHOTS.length) % STORE_SHOTS.length,
        );
      }
    };

    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    window.addEventListener("keydown", onKeyDown);

    return () => {
      document.body.style.overflow = previousOverflow;
      window.removeEventListener("keydown", onKeyDown);
    };
  }, [selectedIndex]);

  const activeShot = selectedIndex !== null ? STORE_SHOTS[selectedIndex] : null;

  return (
    <>
      <div className="grid grid-cols-1 gap-5 sm:grid-cols-2 lg:grid-cols-3">
        {STORE_SHOTS.map((shot, idx) => (
          <button
            key={shot.id}
            type="button"
            onClick={() => setSelectedIndex(idx)}
            className="glass-panel group flex flex-col text-left transition-transform duration-200 hover:-translate-y-1 hover:shadow-[0_0_24px_rgba(0,229,160,0.14),0_12px_28px_rgba(0,0,0,0.34)] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-mint"
          >
            <span aria-hidden="true" className="glass-inner-bevel" />
            <span aria-hidden="true" className="glass-top-streak" />
            <div className="relative aspect-[9/16] w-full overflow-hidden bg-[#0e1015]">
              <img
                src={assetPath(shot.src)}
                alt={`${shot.label} — ${shot.title}`}
                loading="lazy"
                className="h-full w-full object-cover transition-transform duration-300 group-hover:scale-[1.02]"
              />
              <span className="absolute top-3 right-3 inline-flex h-8 w-8 items-center justify-center rounded-full border border-ink/20 bg-[#0b0c0f]/75 text-ink opacity-0 backdrop-blur-md transition-opacity group-hover:opacity-100 group-focus-visible:opacity-100">
                <Maximize2 className="h-3.5 w-3.5" aria-hidden="true" />
              </span>
            </div>

            <div className="relative z-10 flex flex-1 flex-col gap-1.5 border-t border-border/70 p-4">
              <div className="flex items-center justify-between gap-2">
                <span className="font-mono text-[11px] font-semibold tracking-[0.08em] text-mint uppercase">
                  {shot.label}
                </span>
                <span className="font-mono text-[11px] text-ink-tertiary tabular-nums">
                  0{idx + 1} / 0{STORE_SHOTS.length}
                </span>
              </div>
              <h3 className="text-[16px] font-extrabold tracking-[-0.02em] text-ink">
                {shot.title}
              </h3>
              <p className="text-[13px] leading-relaxed text-ink-muted">
                {shot.caption}
              </p>
            </div>
          </button>
        ))}
      </div>

      {activeShot !== null && selectedIndex !== null ? (
        <div
          role="dialog"
          aria-modal="true"
          aria-label={`${activeShot.label} screenshot preview`}
          onClick={() => setSelectedIndex(null)}
          className="fixed inset-0 z-50 flex items-center justify-center bg-[#060709]/88 p-4 backdrop-blur-md sm:p-6"
        >
          <div
            onClick={(e) => e.stopPropagation()}
            className="glass-panel glass-blur relative flex max-h-[92vh] w-full max-w-4xl flex-col gap-4 rounded-3xl p-4 sm:flex-row sm:items-center sm:p-6"
          >
            <span aria-hidden="true" className="glass-inner-bevel" />
            <span aria-hidden="true" className="glass-top-streak" />
            <button
              type="button"
              onClick={() => setSelectedIndex(null)}
              aria-label="Close preview"
              className="absolute top-3 right-3 z-20 inline-flex h-10 w-10 items-center justify-center rounded-full border border-ink/20 bg-surface-raised/90 text-ink transition-colors hover:border-[#6fe2c2]/50 hover:text-mint"
            >
              <X className="h-4 w-4" aria-hidden="true" />
            </button>

            <div className="flex min-h-0 flex-1 items-center justify-center">
              <img
                src={assetPath(activeShot.src)}
                alt={`${activeShot.label} — ${activeShot.title}`}
                className="max-h-[72vh] w-auto rounded-2xl border border-border-strong object-contain sm:max-h-[82vh]"
              />
            </div>

            <div className="flex flex-col gap-4 sm:w-64 sm:shrink-0 sm:pr-6">
              <div>
                <p className="font-mono text-[11px] font-semibold tracking-[0.08em] text-mint uppercase">
                  {activeShot.label} · 0{selectedIndex + 1} / 0{STORE_SHOTS.length}
                </p>
                <h3 className="mt-1.5 text-[22px] font-extrabold leading-tight tracking-[-0.02em] text-ink">
                  {activeShot.title}
                </h3>
                <p className="mt-2 text-[14px] leading-relaxed text-ink-muted">
                  {activeShot.caption}
                </p>
              </div>

              <div className="flex items-center gap-2 pt-2">
                <button
                  type="button"
                  onClick={() =>
                    setSelectedIndex(
                      (selectedIndex - 1 + STORE_SHOTS.length) %
                        STORE_SHOTS.length,
                    )
                  }
                  aria-label="Previous screenshot"
                  className="btn-glass-secondary inline-flex h-11 flex-1 items-center justify-center gap-1 rounded-xl text-[13px] font-bold"
                >
                  <ChevronLeft className="h-4 w-4" aria-hidden="true" />
                  <span>Prev</span>
                </button>
                <button
                  type="button"
                  onClick={() =>
                    setSelectedIndex((selectedIndex + 1) % STORE_SHOTS.length)
                  }
                  aria-label="Next screenshot"
                  className="btn-glass-secondary inline-flex h-11 flex-1 items-center justify-center gap-1 rounded-xl text-[13px] font-bold"
                >
                  <span>Next</span>
                  <ChevronRight className="h-4 w-4" aria-hidden="true" />
                </button>
              </div>
            </div>
          </div>
        </div>
      ) : null}
    </>
  );
}
