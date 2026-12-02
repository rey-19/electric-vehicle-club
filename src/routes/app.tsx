import { createFileRoute, Link, Outlet, useNavigate } from "@tanstack/react-router";
import { useEffect } from "react";
import { useQuery } from "@tanstack/react-query";
import { Home, Trophy, ShieldCheck, LogOut } from "lucide-react";
import { supabase } from "@/integrations/supabase/client";
import { useSession } from "@/hooks/use-session";

export const Route = createFileRoute("/app")({
  head: () => ({
    meta: [
      { title: "Member workspace — ELEKTRA Credits" },
      { name: "description", content: "Your private workspace for ELEKTRA club credits and projects." },
      { property: "og:title", content: "Member workspace — ELEKTRA Credits" },
      { property: "og:description", content: "Your private workspace for the ELEKTRA electric vehicle club." },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary" },
      { name: "robots", content: "noindex" },
    ],
  }),
  component: AppShell,
});

function AppShell() {
  const { session, ready } = useSession();
  const navigate = useNavigate();
  useEffect(() => {
    if (ready && !session) navigate({ to: "/" });
  }, [ready, session, navigate]);
  const isAdmin = useQuery({
    queryKey: ["is-admin", session?.user.id],
    enabled: !!session,
    queryFn: async () => {
      const { data } = await supabase.rpc("has_permission", { _user_id: session!.user.id, _resource: "credits", _action: "edit" });
      return !!data;
    },
  });
  if (!session) return <div className="p-8 text-center text-muted-foreground">Loading…</div>;
  const tab = "flex flex-1 flex-col items-center gap-1 py-2 text-xs text-muted-foreground";
  return (
    <div className="mx-auto min-h-screen max-w-lg pb-24">
      <header className="flex items-center justify-between px-5 pt-6">
        <span className="text-xl font-black tracking-tight">⚡ ELEKTRA</span>
        <button aria-label="Sign out" onClick={() => supabase.auth.signOut()} className="text-muted-foreground">
          <LogOut className="size-5" />
        </button>
      </header>
      <Outlet />
      <nav className="fixed inset-x-0 bottom-0 border-t bg-card">
        <div className="mx-auto flex max-w-lg">
          <Link to="/app" activeOptions={{ exact: true }} className={tab} activeProps={{ className: "text-primary" }}>
            <Home className="size-5" />Home
          </Link>
          <Link to="/app/board" className={tab} activeProps={{ className: "text-primary" }}>
            <Trophy className="size-5" />Rankings
          </Link>
          {isAdmin.data && (
            <Link to="/app/admin" className={tab} activeProps={{ className: "text-primary" }}>
              <ShieldCheck className="size-5" />Admin
            </Link>
          )}
        </div>
      </nav>
    </div>
  );
}
