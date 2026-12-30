import type { ReactNode } from "react";

export type GlassTone = "neutral" | "mint" | "coral" | "amber";

interface GlassCardProps {
  children: ReactNode;
  tone?: GlassTone;
  emphasized?: boolean;
  blur?: boolean;
  mintBottomRim?: boolean;
  topBottomGlow?: boolean;
  className?: string;
}

export function GlassCard({
  children,
  tone = "neutral",
  emphasized = false,
  blur = false,
  mintBottomRim = false,
  topBottomGlow = false,
  className = "",
}: GlassCardProps) {
  const toneClass =
    tone === "mint"
      ? emphasized
        ? "glass-panel-mint-strong"
        : "glass-panel-mint"
      : tone === "coral"
        ? "glass-panel-coral"
        : tone === "amber"
          ? "glass-panel-amber"
          : "";

  const blurClass = blur ? "glass-blur" : "";
  const rimShadowClass = mintBottomRim && tone === "neutral" ? "glass-mint-rim" : "";

  return (
    <div
      className={`glass-panel ${toneClass} ${blurClass} ${rimShadowClass} ${className}`.trim()}
    >
      <span aria-hidden="true" className="glass-inner-bevel" />
      <span
        aria-hidden="true"
        className={`glass-top-streak ${topBottomGlow ? "glass-top-streak-bright" : ""}`.trim()}
      />
      {mintBottomRim || topBottomGlow ? (
        <span
          aria-hidden="true"
          className={`glass-bottom-bloom ${topBottomGlow ? "glass-bottom-bloom-strong" : ""}`.trim()}
        />
      ) : null}
      <div className="relative z-10 h-full">{children}</div>
    </div>
  );
}
