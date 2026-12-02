import { createFileRoute } from "@tanstack/react-router";
import { useQuery } from "@tanstack/react-query";
import { supabase } from "@/integrations/supabase/client";
import { useSession } from "@/hooks/use-session";
import { useLedger, useMembers } from "@/hooks/use-club";

export const Route = createFileRoute("/app/")({
  head: () => ({
    meta: [
      { title: "My credits — ELEKTRA" },
      { name: "description", content: "Your Skill Credit balance and history." },
      { property: "og:title", content: "My credits — ELEKTRA" },
      { property: "og:description", content: "Your Skill Credit balance and history." },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary" },
    ],
  }),
  component: HomePage,
});

function HomePage() {
  const { session } = useSession();
  const members = useMembers();
  const ledger = useLedger();
  const news = useQuery({
    queryKey: ["announcements"],
    queryFn: async () => (await supabase.from("announcements").select("id, title, body").order("published_at", { ascending: false })).data ?? [],
  });
  const me = members.data?.find((m) => m.user_id === session?.user.id);
  const mine = ledger.data?.filter((l) => l.member_id === me?.id) ?? [];
  const total = mine.reduce((s, l) => s + l.amount, 0);
  return (
    <main className="space-y-6 px-5 pt-6">
      <section className="rounded-3xl bg-primary p-6 text-primary-foreground">
        <p className="text-sm font-medium opacity-80">{me ? `Hi, ${me.full_name}` : "Welcome"}</p>
        <p className="mt-2 text-5xl font-black">{total} <span className="text-2xl">SC</span></p>
        <p className="mt-1 text-sm opacity-80">{me?.member_code} · {me?.designation}</p>
      </section>
      <section>
        <h2 className="mb-3 font-semibold">Credit history</h2>
        {mine.length === 0 && <p className="text-sm text-muted-foreground">No credits yet — join a build session to earn some!</p>}
        <ul className="space-y-2">
          {mine.map((l) => (
            <li key={l.id} className="grid grid-cols-[minmax(0,1fr)_auto] items-center rounded-xl border bg-card p-3">
              <div className="min-w-0">
                <p className="truncate text-sm font-medium">{l.reason}</p>
                <p className="text-xs text-muted-foreground">{new Date(l.created_at).toLocaleDateString()} · {l.kind}</p>
              </div>
              <span className={l.amount > 0 ? "font-bold text-primary" : "font-bold text-destructive"}>
                {l.amount > 0 ? "+" : ""}{l.amount}
              </span>
            </li>
          ))}
        </ul>
      </section>
      <section>
        <h2 className="mb-3 font-semibold">Announcements</h2>
        <ul className="space-y-2">
          {news.data?.map((a) => (
            <li key={a.id} className="rounded-xl border bg-card p-3">
              <p className="text-sm font-medium">{a.title}</p>
              <p className="text-xs text-muted-foreground">{a.body}</p>
            </li>
          ))}
        </ul>
      </section>
    </main>
  );
}
