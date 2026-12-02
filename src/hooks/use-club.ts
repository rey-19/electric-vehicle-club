import { useQuery } from "@tanstack/react-query";
import { supabase } from "@/integrations/supabase/client";

export function useMembers() {
  return useQuery({
    queryKey: ["members"],
    queryFn: async () => {
      const { data, error } = await supabase
        .from("members")
        .select("id, full_name, member_code, designation, user_id, member_verticals(verticals(name))")
        .order("full_name");
      if (error) throw error;
      return data;
    },
  });
}

export function useLedger() {
  return useQuery({
    queryKey: ["ledger"],
    queryFn: async () => {
      const { data, error } = await supabase
        .from("credit_ledger")
        .select("id, member_id, amount, kind, reason, created_at")
        .order("created_at", { ascending: false });
      if (error) throw error;
      return data;
    },
  });
}
