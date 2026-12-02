import { Skeleton } from "@/components/ui/skeleton";

/**
 * Placeholder shown while a route loader is resolving. Mirrors the shape of
 * the story feeds (masthead, lead story, card grid, rail) so the layout does
 * not jump when real content arrives.
 */
export function RoutePending() {
  return (
    <div
      className="mx-auto w-full max-w-7xl px-4 py-8 sm:px-6"
      aria-busy="true"
      aria-live="polite"
    >
      <span className="sr-only">Loading stories…</span>

      <div className="border-b border-border pb-6">
        <Skeleton className="h-2.5 w-24" />
        <Skeleton className="mt-3 h-10 w-3/4 max-w-sm sm:h-12" />
        <Skeleton className="mt-3 h-2.5 w-40" />
      </div>

      <div className="mt-8 grid gap-10 lg:grid-cols-12">
        <div className="space-y-6 lg:col-span-8">
          <div className="space-y-3">
            <Skeleton className="aspect-[16/9] w-full rounded-sm" />
            <Skeleton className="h-4 w-4/5" />
            <Skeleton className="h-4 w-3/5" />
          </div>

          <div className="grid gap-6 border-t border-border pt-6 sm:grid-cols-2">
            {Array.from({ length: 4 }).map((_, i) => (
              <div key={i} className="space-y-3">
                <Skeleton className="aspect-[16/10] w-full rounded-sm" />
                <Skeleton className="h-3.5 w-11/12" />
                <Skeleton className="h-3.5 w-2/3" />
                <Skeleton className="h-2.5 w-28" />
              </div>
            ))}
          </div>
        </div>

        <aside className="space-y-6 lg:col-span-4">
          <Skeleton className="h-2.5 w-24" />
          {Array.from({ length: 5 }).map((_, i) => (
            <div key={i} className="flex gap-3">
              <Skeleton className="h-14 w-14 shrink-0 rounded-sm" />
              <div className="flex-1 space-y-2 py-0.5">
                <Skeleton className="h-3.5 w-full" />
                <Skeleton className="h-3.5 w-3/4" />
                <Skeleton className="h-2.5 w-20" />
              </div>
            </div>
          ))}
          <Skeleton className="h-32 w-full rounded-sm" />
        </aside>
      </div>
    </div>
  );
}
