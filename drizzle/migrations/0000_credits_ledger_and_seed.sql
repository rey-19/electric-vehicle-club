CREATE TABLE public.credit_ledger (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  member_id uuid NOT NULL REFERENCES public.members(id),
  amount integer NOT NULL CHECK (amount <> 0 AND amount <= 50),
  kind text NOT NULL DEFAULT 'award' CHECK (kind IN ('award','correction')),
  reason text NOT NULL,
  awarded_by uuid,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX credit_ledger_member_idx ON public.credit_ledger (member_id, created_at DESC);
GRANT SELECT, INSERT ON public.credit_ledger TO authenticated;
GRANT ALL ON public.credit_ledger TO service_role;
ALTER TABLE public.credit_ledger ENABLE ROW LEVEL SECURITY;
CREATE POLICY credit_ledger_read ON public.credit_ledger FOR SELECT TO authenticated USING (true);
CREATE POLICY credit_ledger_insert_admin ON public.credit_ledger FOR INSERT TO authenticated
  WITH CHECK ((SELECT public.has_permission((SELECT auth.uid()), 'credits', 'edit')) AND awarded_by = (SELECT auth.uid()));

CREATE OR REPLACE FUNCTION public.link_member_to_auth_user()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public' AS $$
DECLARE mid uuid; rid uuid; first_user boolean;
BEGIN
  SELECT NOT EXISTS (SELECT 1 FROM public.profiles) INTO first_user;
  SELECT m.id INTO mid FROM public.members m JOIN public.member_private_data d ON d.member_id = m.id
   WHERE lower(d.email) = lower(NEW.email) AND m.user_id IS NULL LIMIT 1;
  IF mid IS NULL THEN
    INSERT INTO public.members (member_code, full_name, user_id)
    VALUES ('EL-' || upper(substr(replace(NEW.id::text,'-',''),1,6)),
            coalesce(NEW.raw_user_meta_data->>'full_name', split_part(NEW.email,'@',1)), NEW.id)
    RETURNING id INTO mid;
    INSERT INTO public.member_private_data (member_id, email, usn) VALUES (mid, NEW.email, 'PENDING');
  ELSE
    UPDATE public.members SET user_id = NEW.id WHERE id = mid;
  END IF;
  INSERT INTO public.profiles (user_id, member_id) VALUES (NEW.id, mid) ON CONFLICT (user_id) DO NOTHING;
  SELECT id INTO rid FROM public.roles WHERE name = CASE WHEN first_user THEN 'Admin' ELSE 'Member' END;
  IF rid IS NOT NULL THEN
    INSERT INTO public.user_roles (user_id, role_id) VALUES (NEW.id, rid) ON CONFLICT DO NOTHING;
  END IF;
  RETURN NEW;
END; $$;

DROP TRIGGER IF EXISTS on_auth_user_created_link ON auth.users;
CREATE TRIGGER on_auth_user_created_link AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.link_member_to_auth_user();

INSERT INTO public.roles (name, level, description) VALUES
 ('Admin', 5, 'Club leadership: awards credits and manages members'),
 ('Member', 1, 'Club member');
INSERT INTO public.permissions (resource, action, label) VALUES
 ('credits','edit','Award credits'),('members','view','View members'),('members','edit','Edit members'),
 ('audit_logs','view','View audit log'),('announcements','edit','Edit announcements'),
 ('roles','view','View roles'),('verticals','edit','Edit verticals');
INSERT INTO public.role_permissions (role_id, permission_id, granted)
 SELECT r.id, p.id, true FROM public.roles r CROSS JOIN public.permissions p WHERE r.name = 'Admin';

INSERT INTO public.verticals (slug, name, kind, description) VALUES
 ('powertrain','Powertrain','technical','Motors, controllers and drive systems'),
 ('battery','Battery Systems','technical','Pack design, BMS and thermal management'),
 ('chassis','Chassis & Vehicle Dynamics','technical','Frame, suspension and steering'),
 ('electronics','Electronics & Software','technical','Telemetry, dashboards and embedded code'),
 ('marketing','Marketing & Media','non-technical','Outreach, sponsors and social media'),
 ('operations','Operations & Finance','non-technical','Budgets, events and logistics');

WITH names(n, d, v) AS (VALUES
 ('Aarav Menon','Team Captain','powertrain'),('Diya Rao','Battery Lead','battery'),
 ('Kabir Shetty','Chassis Lead','chassis'),('Ananya Iyer','Firmware Engineer','electronics'),
 ('Rohan Kulkarni','Motor Tester','powertrain'),('Meera Nair','Media Lead','marketing'),
 ('Ishaan Gowda','Ops Coordinator','operations'),('Sneha Pai','BMS Developer','battery'),
 ('Vikram Hegde','Suspension Designer','chassis'),('Tara Bhat','Telemetry Engineer','electronics')
), ins AS (
 INSERT INTO public.members (member_code, full_name, designation)
 SELECT 'EL-' || lpad(row_number() OVER ()::text, 3, '0'), n, d FROM names RETURNING id, full_name
)
INSERT INTO public.member_verticals (member_id, vertical_id, is_primary)
SELECT ins.id, v.id, true FROM ins JOIN names ON names.n = ins.full_name JOIN public.verticals v ON v.slug = names.v;

INSERT INTO public.credit_ledger (member_id, amount, reason)
SELECT id, 10 + (abs(hashtext(full_name)) % 40), 'Workshop contribution' FROM public.members;
INSERT INTO public.credit_ledger (member_id, amount, reason)
SELECT id, 5 + (abs(hashtext(member_code)) % 20), 'Track day support' FROM public.members;

INSERT INTO public.announcements (title, body) VALUES
 ('Track day this Saturday','Bring safety gear. Prototype EV-02 goes on the test track at 9 AM.'),
 ('Battery pack review','Battery Systems presents the new 48V pack design on Thursday.');