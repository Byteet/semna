"use client";
import { useEffect, useRef } from "react";

/**
 * A short, muted, looping screen recording of the app (for example the Liquid Glass navigation with content scrolling
 * under it). It only plays when the reader has not asked for reduced motion; otherwise the poster stays.
 */
export function AppClip({ base, poster, label, width, height }: { base: string; poster: string; label: string; width: number; height: number }) {
  const ref = useRef<HTMLVideoElement>(null);
  useEffect(() => {
    const v = ref.current;
    if (!v) return;
    const mq = window.matchMedia("(prefers-reduced-motion: reduce)");
    const apply = () => (mq.matches ? v.pause() : void v.play().catch(() => {}));
    apply();
    mq.addEventListener("change", apply);
    return () => mq.removeEventListener("change", apply);
  }, []);
  return (
    <video ref={ref} className="app-img" muted loop playsInline preload="metadata" poster={poster} aria-label={label} width={width} height={height}>
      <source src={`${base}.webm`} type="video/webm" />
      <source src={`${base}.mp4`} type="video/mp4" />
    </video>
  );
}
