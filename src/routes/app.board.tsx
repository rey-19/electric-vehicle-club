import { createFileRoute } from "@tanstack/react-router";
import { useLedger, useMembers } from "@/hooks/use-club";
import { balances } from "@/lib/credits";

export const Route = createFileRoute("/app/board")({
  head: () => ({
    meta: [
      { title: "Rankings — ELEKTRA" },
      { name: "description", content: "Skill Credit rankings across the EV club." },
      { property: "og:title", content: "Rankings — ELEKTRA" },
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
    <main className="px-5 pt-6">
      <h1 className="mb-4 text-2xl font-bold">Rankings</h1>
      <ol className="space-y-2">
        {ranked.map((m, i) => (
          <li key={m.id} className="grid grid-cols-[auto_minmax(0,1fr)_auto] items-center gap-3 rounded-xl border bg-card p-3">
            <span className="w-6 text-center font-black text-primary">{i + 1}</span>
            <div className="min-w-0">
              <p className="truncate text-sm font-medium">{m.full_name}</p>
              <p className="truncate text-xs text-muted-foreground">
                {m.member_verticals[0]?.verticals?.name ?? m.designation}
              </p>
            </div>
            <span className="font-bold">{b.get(m.id) ?? 0} SC</span>
          </li>
        ))}
      </ol>
    </main>
  );
}
