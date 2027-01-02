"use client";

import { useEffect } from "react";

export function RevealOnScroll() {
  useEffect(() => {
    const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
    if (reducedMotion.matches || !("IntersectionObserver" in window)) return;

    const targets = document.querySelectorAll<HTMLElement>(
      "main section, main .glass-panel",
    );
    document.documentElement.classList.add("motion-ready");

    targets.forEach((target) => {
      target.dataset.reveal = "";
      const siblings = Array.from(target.parentElement?.children ?? []).filter(
        (sibling) => sibling instanceof HTMLElement && sibling.hasAttribute("data-reveal"),
      );
      target.style.setProperty(
        "--reveal-delay",
        `${Math.min(siblings.indexOf(target), 5) * 65}ms`,
      );
    });

    const observer = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (!entry.isIntersecting) return;
          entry.target.classList.add("is-visible");
          observer.unobserve(entry.target);
        });
      },
      { threshold: 0.12, rootMargin: "0px 0px -32px 0px" },
    );

    targets.forEach((target) => observer.observe(target));
    return () => observer.disconnect();
  }, []);

  return null;
}
