import Link from "next/link";
import { Download } from "lucide-react";
import { SITE, assetPath } from "@/lib/site-config";

export function Navbar() {
  return (
    <header className="sticky top-0 z-40 px-4 pt-3 sm:px-6">
      <div className="mx-auto max-w-6xl">
        <nav
          aria-label="Primary navigation"
          className="glass-panel glass-blur glass-mint-rim relative flex h-14 items-center justify-between rounded-full px-4 sm:px-5"
        >
          <span aria-hidden="true" className="glass-inner-bevel" />
          <span aria-hidden="true" className="glass-top-streak" />
          <span aria-hidden="true" className="glass-bottom-bloom" />

          <Link
            href="/"
            className="relative z-10 flex min-h-11 items-center gap-2.5 rounded-full pr-2 text-ink transition-opacity hover:opacity-90"
          >
            <img
              src={assetPath("/assets/icon.png")}
              alt="CornerCut logo"
              width={28}
              height={28}
              className="h-7 w-7 rounded-lg"
            />
            <span className="text-[16px] font-extrabold tracking-[-0.02em]">
              {SITE.name}
            </span>
          </Link>

          <div className="relative z-10 hidden items-center gap-6 text-[13px] font-bold text-ink-muted md:flex">
            <Link
              href="/#features"
              className="nav-link transition-colors hover:text-ink"
            >
              Features
            </Link>
            <Link
              href="/#gallery"
              className="nav-link transition-colors hover:text-ink"
            >
              Screenshots
            </Link>
            <Link
              href="/#events"
              className="nav-link transition-colors hover:text-ink"
            >
              Events
            </Link>
            <Link
              href="/privacy/"
              className="nav-link transition-colors hover:text-ink"
            >
              Privacy
            </Link>
          </div>

          <div className="relative z-10 flex items-center gap-2">
            <Link
              href="/privacy/"
              className="flex min-h-9 items-center rounded-full px-3 text-[13px] font-bold text-ink-muted transition-colors hover:text-ink md:hidden"
            >
              Privacy
            </Link>
            <Link
              href="/#download"
              className="inline-flex min-h-9 items-center gap-1.5 rounded-full border border-[#6fe2c2]/55 bg-[#0e2a22]/85 px-3.5 text-[13px] font-extrabold text-mint shadow-[inset_0_1px_0_rgba(156,253,224,0.28),0_0_14px_rgba(0,229,160,0.14)] transition-colors hover:bg-[#163d31]"
            >
              <Download className="h-3.5 w-3.5" aria-hidden="true" />
              <span>Install</span>
            </Link>
          </div>
        </nav>
      </div>
    </header>
  );
}
