import { createFileRoute, useNavigate } from "@tanstack/react-router";
import { useEffect, useState, type FormEvent } from "react";
import { ArrowRight, LoaderCircle, Zap } from "lucide-react";
import evScene from "@/assets/elektra-lilac-ev-scene.webp";
import { supabase } from "@/integrations/supabase/client";
import { useSession } from "@/hooks/use-session";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";

export const Route = createFileRoute("/")({
  head: () => ({
    meta: [
      { title: "Sign in — Electric Vehicle Club" },
      { name: "description", content: "Member sign-in for the Electric Vehicle Club." },
      { property: "og:title", content: "Electric Vehicle Club" },
      { property: "og:description", content: "Member access and Skill Credits for the Electric Vehicle Club." },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary" },
    ],
  }),
  component: SignIn,
});

function SignIn() {
  const { session } = useSession();
  const navigate = useNavigate();
  const [mode, setMode] = useState<"in" | "up">("in");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [name, setName] = useState("");
  const [msg, setMsg] = useState<{ text: string; tone: "error" | "success" } | null>(null);
  const [busy, setBusy] = useState(false);

  useEffect(() => {
    if (session) navigate({ to: "/app" });
  }, [session, navigate]);

  async function submit(e: FormEvent) {
    e.preventDefault();
    setBusy(true);
    setMsg(null);
    try {
      if (mode === "in") {
        const { error } = await supabase.auth.signInWithPassword({ email, password });
        if (error) setMsg({ text: error.message, tone: "error" });
      } else {
        const { data, error } = await supabase.auth.signUp({
          email,
          password,
          options: { emailRedirectTo: window.location.origin, data: { full_name: name } },
        });
        if (error) setMsg({ text: error.message, tone: "error" });
        else if (!data.session) {
          setMsg({ text: "Check your email to confirm your account, then sign in.", tone: "success" });
        }
      }
    } catch {
      setMsg({ text: "We couldn't connect just now. Please try again.", tone: "error" });
    } finally {
      setBusy(false);
    }
  }

  return (
    <main className="relative isolate min-h-svh overflow-hidden bg-signin-lilac text-signin-ink">
      <div className="pointer-events-none absolute inset-0 overflow-hidden" aria-hidden="true">
        <img
          src={evScene}
          alt=""
          className="car-scene absolute bottom-0 right-0 h-[38svh] w-[82%] object-contain object-right-bottom opacity-50 motion-safe:animate-car-glide sm:h-[48svh] md:h-[76svh] md:w-[62%] md:opacity-100"
        />
      </div>
      <div className="relative z-10 mx-auto grid min-h-svh max-w-[1440px] grid-cols-1 items-start gap-8 px-5 py-8 sm:px-8 md:grid-cols-[minmax(0,1fr)_minmax(360px,410px)] md:items-center md:gap-10 md:px-10 lg:gap-16 lg:px-16">
        <section className="hidden max-w-xl flex-col justify-center md:flex">
          <div className="flex items-center gap-3">
            <div className="flex size-11 items-center justify-center rounded-md bg-signin-ink text-signin-action-foreground">
              <Zap className="size-5 text-primary" />
            </div>
            <span className="text-xl font-black">ELEKTRA</span>
          </div>
          <p className="mt-12 text-sm font-semibold uppercase text-signin-ink/75">
            Electric Vehicle Club
          </p>
          <h1 className="mt-4 max-w-md text-5xl font-black leading-[1.02]">
            Electric motion. Made together.
          </h1>
          <p className="mt-5 max-w-md text-lg leading-7 text-signin-ink/80">
            Design, engineer, and bring an electric vehicle to life—one skill at a time.
          </p>
        </section>

        <section className="mx-auto w-full max-w-[410px] md:mx-0">
          <form
            onSubmit={submit}
            className="space-y-5 rounded-lg border border-signin-outline bg-signin-panel/95 p-6 shadow-signin-panel backdrop-blur-md sm:p-8"
          >
            <div className="flex items-center gap-3 md:hidden">
              <div className="flex size-10 items-center justify-center rounded-md bg-signin-ink text-signin-action-foreground">
                <Zap className="size-5 text-primary" />
              </div>
              <div>
                <p className="font-black">ELEKTRA</p>
                <p className="text-sm text-signin-muted">Electric Vehicle Club · Skill Credits</p>
              </div>
            </div>
            <div>
              <p className="text-sm font-semibold text-signin-muted">
                {mode === "in" ? "MEMBER ACCESS" : "JOIN THE CLUB"}
              </p>
              <h2 className="mt-2 text-2xl font-bold">
                {mode === "in" ? "Welcome back" : "Create your account"}
              </h2>
              <p className="mt-1 text-sm text-signin-muted">
                {mode === "in" ? "Sign in to your ELEKTRA account." : "Get started with your club account."}
              </p>
            </div>

            {mode === "up" && (
              <div className="space-y-1.5">
                <Label htmlFor="name" className="text-signin-panel-foreground">Full name</Label>
                <Input
                  id="name"
                  autoComplete="name"
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  required
                  className="border-signin-outline bg-signin-input text-signin-panel-foreground placeholder:text-signin-muted focus-visible:ring-signin-ink"
                />
              </div>
            )}
            <div className="space-y-1.5">
              <Label htmlFor="email" className="text-signin-panel-foreground">Email</Label>
              <Input
                id="email"
                type="email"
                autoComplete="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                required
                className="border-signin-outline bg-signin-input text-signin-panel-foreground placeholder:text-signin-muted focus-visible:ring-signin-ink"
              />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="password" className="text-signin-panel-foreground">Password</Label>
              <Input
                id="password"
                type="password"
                autoComplete={mode === "in" ? "current-password" : "new-password"}
                minLength={6}
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                required
                className="border-signin-outline bg-signin-input text-signin-panel-foreground placeholder:text-signin-muted focus-visible:ring-signin-ink"
              />
            </div>
            {msg && (
              <p
                role="status"
                aria-live="polite"
                className={`text-sm ${msg.tone === "error" ? "text-destructive" : "text-signin-ink"}`}
              >
                {msg.text}
              </p>
            )}
            <Button
              type="submit"
              className="h-12 w-full bg-signin-ink text-signin-action-foreground hover:bg-signin-ink/90 focus-visible:ring-signin-ink"
              disabled={busy}
            >
              {busy ? (
                <><LoaderCircle className="animate-spin" />Please wait</>
              ) : (
                <>{mode === "in" ? "Sign in" : "Create account"}<ArrowRight /></>
              )}
            </Button>
            <div className="text-center text-sm text-signin-muted">
              {mode === "in" ? "New to the club?" : "Already have an account?"}{" "}
              <Button
                type="button"
                variant="link"
                className="h-auto p-0 font-semibold text-signin-ink"
                onClick={() => {
                  setMode(mode === "in" ? "up" : "in");
                  setMsg(null);
                }}
              >
                {mode === "in" ? "Create an account" : "Sign in"}
              </Button>
            </div>
          </form>
          <p className="mt-4 text-center text-xs text-signin-ink/75 md:hidden">
            Design · Engineer · Drive
          </p>
        </section>
      </div>
    </main>
  );
}
