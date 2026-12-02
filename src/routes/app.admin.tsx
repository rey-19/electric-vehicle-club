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

export const Route = createFileRoute("/app/admin")({
  head: () => ({
    meta: [
      { title: "Admin — ELEKTRA" },
      { name: "description", content: "Award Skill Credits to club members." },
      { property: "og:title", content: "Admin — ELEKTRA" },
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
  const [memberId, setMemberId] = useState("");
  const [amount, setAmount] = useState("10");
  const [kind, setKind] = useState<"award" | "correction">("award");
  const [reason, setReason] = useState("");
  const [msg, setMsg] = useState<string | null>(null);

  const award = useMutation({
    mutationFn: async () => {
      const { error } = await supabase.from("credit_ledger").insert({
        member_id: memberId, amount: Number(amount), kind, reason: reason.trim(), awarded_by: session!.user.id,
      });
      if (error) throw new Error("You don't have permission to award credits.");
    },
    onSuccess: () => {
      setMsg("Credits saved.");
      setReason("");
      qc.invalidateQueries({ queryKey: ["ledger"] });
    },
    onError: (e) => setMsg(e.message),
  });

  function submit(e: FormEvent) {
    e.preventDefault();
    const err = !memberId ? "Pick a member." : validateAward(Number(amount), reason);
    if (err) return setMsg(err);
    award.mutate();
  }

  return (
    <main className="px-5 pt-6">
      <h1 className="mb-4 text-2xl font-bold">Award credits</h1>
      <form onSubmit={submit} className="space-y-4 rounded-2xl border bg-card p-5">
        <div className="space-y-1.5">
          <Label htmlFor="member">Member</Label>
          <select id="member" value={memberId} onChange={(e) => setMemberId(e.target.value)} className="h-10 w-full rounded-md border bg-background px-3 text-sm">
            <option value="">Choose…</option>
            {members.data?.map((m) => <option key={m.id} value={m.id}>{m.full_name} ({m.member_code})</option>)}
          </select>
        </div>
        <div className="space-y-1.5">
          <Label htmlFor="type">Type</Label>
          <select id="type" value={kind} onChange={(e) => setKind(e.target.value as "award" | "correction")} className="h-10 w-full rounded-md border bg-background px-3 text-sm">
            <option value="award">Award</option>
            <option value="correction">Correction (use a negative amount to take back)</option>
          </select>
        </div>
        <div className="space-y-1.5">
          <Label htmlFor="amount">Amount (max {MAX_AWARD} SC)</Label>
          <Input id="amount" type="number" max={MAX_AWARD} value={amount} onChange={(e) => setAmount(e.target.value)} />
        </div>
        <div className="space-y-1.5">
          <Label htmlFor="reason">Reason</Label>
          <Input id="reason" value={reason} onChange={(e) => setReason(e.target.value)} placeholder="Wired the motor controller" />
        </div>
        {msg && <p className="text-sm text-primary">{msg}</p>}
        <Button type="submit" className="w-full" disabled={award.isPending}>Save</Button>
      </form>
      <p className="mt-4 text-xs text-muted-foreground">Entries can't be edited or deleted — fix mistakes with a correction.</p>
    </main>
  );
}
