"use client";

import { useEffect, useState } from "react";

import {
  heroWorkflowIntervalMs,
  heroWorkflowPhrases,
} from "@/lib/help-center-home";

type HeroTickerProps = {
  phrases?: readonly string[];
  intervalMs?: number;
};

export function HeroTicker({
  phrases = heroWorkflowPhrases,
  intervalMs = heroWorkflowIntervalMs,
}: HeroTickerProps) {
  const [phraseIndex, setPhraseIndex] = useState(0);

  useEffect(() => {
    if (phrases.length < 2 || intervalMs <= 0) {
      return undefined;
    }

    const prefersReducedMotion = window.matchMedia(
      "(prefers-reduced-motion: reduce)",
    ).matches;

    if (prefersReducedMotion) {
      return undefined;
    }

    const timer = window.setInterval(() => {
      setPhraseIndex((current) => (current + 1) % phrases.length);
    }, intervalMs);

    return () => window.clearInterval(timer);
  }, [intervalMs, phrases]);

  const phrase = phrases[phraseIndex] ?? "";

  return (
    <div className="hc-hero-ticker" aria-live="polite" aria-atomic="true">
      <span className="hc-hero-ticker__label">Workflow pulse</span>
      <span className="hc-hero-ticker__value">{phrase}</span>
    </div>
  );
}
