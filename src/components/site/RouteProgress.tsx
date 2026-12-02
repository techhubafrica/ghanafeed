import { useEffect, useRef, useState } from "react";
import { useRouterState } from "@tanstack/react-router";

/**
 * Slim Ghana-flag progress bar pinned to the top of the viewport.
 * Gives immediate feedback while a route loader is fetching, so taps on
 * section tabs, search submits and pagination never feel unresponsive.
 */
export function RouteProgress() {
  const isLoading = useRouterState({ select: (s) => s.isLoading });
  const [visible, setVisible] = useState(false);
  const [progress, setProgress] = useState(0);
  const started = useRef(false);
  const hideTimer = useRef<number | null>(null);

  useEffect(() => {
    if (typeof window === "undefined") return;

    if (isLoading) {
      started.current = true;
      if (hideTimer.current !== null) {
        window.clearTimeout(hideTimer.current);
        hideTimer.current = null;
      }
      setVisible(true);
      setProgress((p) => (p > 0 && p < 100 ? p : 12));

      const grow = window.setInterval(() => {
        setProgress((p) => {
          if (p >= 90) return p;
          return Math.min(90, p + Math.max(1, (90 - p) * 0.14));
        });
      }, 240);

      return () => window.clearInterval(grow);
    }

    if (!started.current) return;
    started.current = false;

    setProgress(100);
    hideTimer.current = window.setTimeout(() => {
      setVisible(false);
      setProgress(0);
      hideTimer.current = null;
    }, 280);

    return () => {
      if (hideTimer.current !== null) {
        window.clearTimeout(hideTimer.current);
        hideTimer.current = null;
      }
    };
  }, [isLoading]);

  useEffect(() => {
    return () => {
      if (hideTimer.current !== null) window.clearTimeout(hideTimer.current);
    };
  }, []);

  return (
    <div
      role="progressbar"
      aria-label="Loading page"
      aria-hidden={!visible}
      aria-valuemin={0}
      aria-valuemax={100}
      aria-valuenow={Math.round(progress)}
      className={`gf-route-progress${visible ? " is-visible" : ""}`}
    >
      <span style={{ transform: `scaleX(${progress / 100})` }} />
    </div>
  );
}
