import { createFileRoute, Link, Outlet, useNavigate } from "@tanstack/react-router";
import { useEffect } from "react";
import { useQuery } from "@tanstack/react-query";
import { Home, Trophy, ShieldCheck, LogOut, Zap } from "lucide-react";
import { supabase } from "@/integrations/supabase/client";
import { useSession } from "@/hooks/use-session";
import { Button } from "@/components/ui/button";

export const Route = createFileRoute("/app")({
  head: () => ({
    meta: [
      { title: "Member workspace — Electric Vehicle Club" },
      { name: "description", content: "Your private Electric Vehicle Club member workspace." },
      { property: "og:title", content: "Member workspace — Electric Vehicle Club" },
      { property: "og:description", content: "Your private workspace for the Electric Vehicle Club." },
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
  const userId = session?.user.id;
  const isAdmin = useQuery({
    queryKey: ["is-admin", userId],
    enabled: Boolean(userId),
    queryFn: async () => {
      if (!userId) return false;
      const { data } = await supabase.rpc("has_permission", { _user_id: userId, _resource: "credits", _action: "edit" });
      return !!data;
    },
  });
  if (!session) return <div className="p-8 text-center text-muted-foreground">Loading…</div>;
  const tab = "flex min-h-16 flex-1 flex-col items-center justify-center gap-1 py-2 text-xs text-muted-foreground transition-colors";
  return (
    <div className="mx-auto min-h-svh max-w-3xl pb-24">
      <header className="flex items-center justify-between gap-4 px-5 pt-5">
        <div className="flex min-w-0 items-center gap-3">
          <div className="flex size-10 shrink-0 items-center justify-center rounded-md bg-primary text-primary-foreground">
            <Zap className="size-5" />
          </div>
          <div className="min-w-0">
            <p className="font-black leading-tight">ELEKTRA</p>
            <p className="truncate text-xs text-muted-foreground">Electric Vehicle Club</p>
          </div>
        </div>
        <Button aria-label="Sign out" title="Sign out" variant="ghost" size="icon" onClick={() => void supabase.auth.signOut()}>
          <LogOut className="size-5" />
        </Button>
      </header>
      <Outlet />
      <nav aria-label="Club navigation" className="fixed inset-x-0 bottom-0 z-30 border-t bg-background/95 backdrop-blur-md">
        <div className="mx-auto flex max-w-3xl">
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
