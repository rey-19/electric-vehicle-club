import { createFileRoute } from "@tanstack/react-router";
import { useState, type FormEvent } from "react";
import { useMutation, useQueryClient } from "@tanstack/react-query";
import { supabase } from "@/integrations/supabase/client";
import { useSession } from "@/hooks/use-session";
import { useMembers } from "@/hooks/use-club";
import { MAX_AWARD, validateAward } from "@/lib/credits";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Badge } from "@/components/ui/badge";

export const Route = createFileRoute("/app/admin")({
  head: () => ({
    meta: [
      { title: "Credit admin — Electric Vehicle Club" },
      { name: "description", content: "Award Skill Credits to club members." },
      { property: "og:title", content: "Credit admin — Electric Vehicle Club" },
      { property: "og:description", content: "Award Skill Credits to club members." },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary" },
    ],
  }),
  component: Admin,
});

function Admin() {
  const { session } = useSession();
  const members = useMembers();
  const qc = useQueryClient();
  const userId = session?.user.id;
  const [memberId, setMemberId] = useState("");
  const [amount, setAmount] = useState("10");
  const [kind, setKind] = useState<"award" | "correction">("award");
  const [reason, setReason] = useState("");
  const [feedback, setFeedback] = useState<{ text: string; tone: "error" | "success" } | null>(null);

  const award = useMutation({
    mutationFn: async () => {
      if (!userId) throw new Error("Please sign in again to continue.");
      const { error } = await supabase.from("credit_ledger").insert({
        member_id: memberId, amount: Number(amount), kind, reason: reason.trim(), awarded_by: userId,
      });
      if (error) throw new Error("This entry could not be saved. Check your admin access and try again.");
    },
    onSuccess: () => {
      setFeedback({ text: "Credit entry recorded.", tone: "success" });
      setReason("");
      qc.invalidateQueries({ queryKey: ["ledger"] });
    },
    onError: (e) => setFeedback({ text: e.message, tone: "error" }),
  });

  function submit(e: FormEvent) {
    e.preventDefault();
    const err = !memberId ? "Pick a member." : validateAward(Number(amount), reason);
    if (err) return setFeedback({ text: err, tone: "error" });
    award.mutate();
  }

  return (
    <main className="space-y-5 px-5 pt-7">
      <div>
        <p className="text-xs font-semibold uppercase text-primary">Administration</p>
        <div className="mt-1 flex items-center justify-between gap-3">
          <div>
            <h1 className="text-2xl font-bold">Credit desk</h1>
            <p className="mt-1 text-sm text-muted-foreground">Record an award or a correction.</p>
          </div>
          <Badge variant="outline" className="shrink-0">{members.data?.length ?? 0} members</Badge>
        </div>
      </div>
      <form onSubmit={submit} className="space-y-5 rounded-lg border bg-card p-5 sm:p-6">
        <div className="space-y-1.5">
          <Label htmlFor="member">Club member</Label>
          <select id="member" value={memberId} onChange={(e) => setMemberId(e.target.value)} className="h-11 w-full rounded-md border border-input bg-background px-3 text-sm text-foreground outline-none focus-visible:ring-2 focus-visible:ring-ring">
            <option value="">Choose a member</option>
            {members.data?.map((m) => <option key={m.id} value={m.id}>{m.full_name} ({m.member_code})</option>)}
          </select>
        </div>
        <div className="space-y-1.5">
          <Label htmlFor="type">Type</Label>
          <select id="type" value={kind} onChange={(e) => setKind(e.target.value as "award" | "correction")} className="h-11 w-full rounded-md border border-input bg-background px-3 text-sm text-foreground outline-none focus-visible:ring-2 focus-visible:ring-ring">
            <option value="award">Award</option>
            <option value="correction">Correction (use a negative amount to reduce)</option>
          </select>
        </div>
        <div className="space-y-1.5">
          <Label htmlFor="amount">{kind === "award" ? `Award amount (max ${MAX_AWARD} SC)` : "Adjustment amount"}</Label>
          <Input id="amount" type="number" max={kind === "award" ? MAX_AWARD : undefined} value={amount} onChange={(e) => setAmount(e.target.value)} />
        </div>
        <div className="space-y-1.5">
          <Label htmlFor="reason">Reason</Label>
          <Input id="reason" value={reason} onChange={(e) => setReason(e.target.value)} placeholder="Motor controller wiring" />
        </div>
        {feedback && <p role="status" aria-live="polite" className={feedback.tone === "error" ? "text-sm text-destructive" : "text-sm text-primary"}>{feedback.text}</p>}
        {!members.data?.length && <p className="text-sm text-muted-foreground">No club members are available yet.</p>}
        <Button type="submit" className="h-11 w-full" disabled={award.isPending || !members.data?.length}>
          {award.isPending ? "Recording…" : "Record credit entry"}
        </Button>
      </form>
      <p className="text-xs leading-5 text-muted-foreground">Credit history is permanent. If an entry is wrong, add a correction instead of deleting it.</p>
    </main>
  );
}
