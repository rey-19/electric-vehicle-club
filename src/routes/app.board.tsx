import { createFileRoute } from "@tanstack/react-router";
import { useLedger, useMembers } from "@/hooks/use-club";
import { balances } from "@/lib/credits";

export const Route = createFileRoute("/app/board")({
  head: () => ({
    meta: [
      { title: "Rankings — Electric Vehicle Club" },
      { name: "description", content: "Skill Credit rankings across the EV club." },
      { property: "og:title", content: "Rankings — Electric Vehicle Club" },
      { property: "og:description", content: "Skill Credit rankings across the EV club." },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary" },
    ],
  }),
  component: Board,
});

function Board() {
  const members = useMembers();
  const ledger = useLedger();
  const b = balances(ledger.data ?? []);
  const ranked = [...(members.data ?? [])].sort((x, y) => (b.get(y.id) ?? 0) - (b.get(x.id) ?? 0));
  return (
    <main className="px-5 pt-7">
      <p className="text-xs font-semibold uppercase text-primary">Community</p>
      <div className="mt-1 flex items-end justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold">Club rankings</h1>
          <p className="mt-1 text-sm text-muted-foreground">Skill Credits earned across the club.</p>
        </div>
        <span className="shrink-0 text-xs text-muted-foreground">{ranked.length} members</span>
      </div>
      <ol className="mt-5 divide-y divide-border border-y">
        {ranked.length === 0 && <li className="py-6 text-sm text-muted-foreground">Standings will appear once member records are added.</li>}
        {ranked.map((m, i) => (
          <li key={m.id} className="grid min-h-20 grid-cols-[2.5rem_minmax(0,1fr)_auto] items-center gap-3 py-3">
            <span className={i < 3 ? "flex size-9 items-center justify-center rounded-full bg-primary/10 text-sm font-black text-primary" : "flex size-9 items-center justify-center text-sm font-semibold text-muted-foreground"}>{i + 1}</span>
            <div className="min-w-0">
              <p className="truncate text-sm font-medium">{m.full_name}</p>
              <p className="truncate text-xs text-muted-foreground">
                {m.member_verticals[0]?.verticals?.name ?? m.designation}
              </p>
            </div>
            <span className="text-right font-bold tabular-nums">{b.get(m.id) ?? 0}<span className="ml-1 text-xs font-medium text-muted-foreground">SC</span></span>
          </li>
        ))}
      </ol>
      <p className="mt-4 text-xs leading-5 text-muted-foreground">Rankings show member names and Skill Credit totals only.</p>
    </main>
  );
}
