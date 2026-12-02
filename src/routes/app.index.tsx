import { createFileRoute } from "@tanstack/react-router";
import { useQuery } from "@tanstack/react-query";
import { ArrowDownLeft, ArrowUpRight, Medal } from "lucide-react";
import { supabase } from "@/integrations/supabase/client";
import { useSession } from "@/hooks/use-session";
import { useLedger, useMembers } from "@/hooks/use-club";
import { balances } from "@/lib/credits";

export const Route = createFileRoute("/app/")({
  head: () => ({
    meta: [
      { title: "My credits — Electric Vehicle Club" },
      { name: "description", content: "Your Skill Credit balance and recent club activity." },
      { property: "og:title", content: "My credits — Electric Vehicle Club" },
      { property: "og:description", content: "Your Skill Credit balance and recent club activity." },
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
    queryFn: async () => {
      const { data, error } = await supabase
        .from("announcements")
        .select("id, title, body, published_at")
        .eq("is_published", true)
        .order("published_at", { ascending: false });
      if (error) throw error;
      return data;
    },
  });
  const me = members.data?.find((member) => member.user_id === session?.user.id);
  const mine = ledger.data?.filter((entry) => entry.member_id === me?.id) ?? [];
  const total = mine.reduce((sum, entry) => sum + entry.amount, 0);
  const roster = members.data ?? [];
  const totals = balances(ledger.data ?? []);
  const ranked = [...roster].sort((a, b) => (totals.get(b.id) ?? 0) - (totals.get(a.id) ?? 0));
  const rank = me ? ranked.findIndex((member) => member.id === me.id) + 1 : 0;

  return (
    <main className="space-y-8 px-5 pt-7">
      <div>
        <p className="text-xs font-semibold uppercase text-primary">Member home</p>
        <h1 className="mt-1 text-2xl font-bold">
          {me ? `Welcome, ${me.full_name.split(" ")[0]}` : "Your club dashboard"}
        </h1>
        <p className="mt-1 text-sm text-muted-foreground">Electric Vehicle Club · Skill Credits</p>
      </div>

      <section className="grid gap-5 rounded-lg border bg-card p-5 sm:grid-cols-[minmax(0,1.3fr)_minmax(180px,0.7fr)] sm:items-center sm:p-7">
        <div>
          <p className="text-sm font-semibold uppercase text-muted-foreground">Skill Credit balance</p>
          <p className="mt-2 text-6xl font-black tabular-nums">
            {total}<span className="ml-2 text-2xl font-bold text-primary">SC</span>
          </p>
          <p className="mt-2 text-sm text-muted-foreground">
            {me?.member_code ? `${me.member_code} · ${me.designation}` : "Your recorded club credits, in one place."}
          </p>
        </div>
        <div className="grid grid-cols-2 gap-4 border-t pt-4 sm:border-l sm:border-t-0 sm:pl-5 sm:pt-0">
          <div>
            <p className="text-xs uppercase text-muted-foreground">Club rank</p>
            <p className="mt-1 flex items-center gap-2 text-2xl font-bold">
              {rank ? `#${rank}` : "—"}<Medal className="size-5 text-primary" />
            </p>
          </div>
          <div>
            <p className="text-xs uppercase text-muted-foreground">Members</p>
            <p className="mt-1 text-2xl font-bold tabular-nums">{roster.length}</p>
          </div>
        </div>
      </section>

      {!me && (
        <p className="border-l-2 border-primary px-4 py-2 text-sm text-muted-foreground">
          Your member record is not linked yet. Ask a club administrator to connect your account.
        </p>
      )}

      <section>
        <div className="flex items-baseline justify-between gap-3 border-b pb-3">
          <h2 className="text-lg font-semibold">Credit history</h2>
          <span className="text-xs text-muted-foreground">
            {mine.length} {mine.length === 1 ? "entry" : "entries"}
          </span>
        </div>
        <ul className="divide-y divide-border">
          {mine.length === 0 ? (
            <li className="py-5 text-sm text-muted-foreground">
              No credit entries have been recorded for your account yet.
            </li>
          ) : mine.map((entry) => (
            <li key={entry.id} className="grid grid-cols-[auto_minmax(0,1fr)_auto] items-center gap-3 py-4">
              <span className={entry.amount >= 0
                ? "flex size-9 items-center justify-center rounded-full bg-primary/10 text-primary"
                : "flex size-9 items-center justify-center rounded-full bg-destructive/10 text-destructive"}>
                {entry.amount >= 0 ? <ArrowUpRight className="size-4" /> : <ArrowDownLeft className="size-4" />}
              </span>
              <div className="min-w-0">
                <p className="truncate text-sm font-medium">{entry.reason}</p>
                <p className="text-xs text-muted-foreground">
                  {new Date(entry.created_at).toLocaleDateString()} · {entry.kind}
                </p>
              </div>
              <span className={entry.amount >= 0
                ? "font-bold tabular-nums text-primary"
                : "font-bold tabular-nums text-destructive"}>
                {entry.amount > 0 ? "+" : ""}{entry.amount} SC
              </span>
            </li>
          ))}
        </ul>
      </section>

      <section>
        <div className="flex items-baseline justify-between gap-3 border-b pb-3">
          <h2 className="text-lg font-semibold">Club announcements</h2>
          <span className="text-xs text-muted-foreground">Latest updates</span>
        </div>
        <ul className="divide-y divide-border">
          {news.data?.length ? news.data.map((announcement) => (
            <li key={announcement.id} className="py-4">
              <p className="font-medium">{announcement.title}</p>
              <p className="mt-1 text-sm leading-6 text-muted-foreground">{announcement.body}</p>
              {announcement.published_at && (
                <p className="mt-2 text-xs text-muted-foreground">
                  {new Date(announcement.published_at).toLocaleDateString()}
                </p>
              )}
            </li>
          )) : (
            <li className="py-5 text-sm text-muted-foreground">No new announcements.</li>
          )}
        </ul>
      </section>
    </main>
  );
}