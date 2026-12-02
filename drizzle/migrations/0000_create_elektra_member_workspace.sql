CREATE TYPE public.member_status AS ENUM ('active', 'inactive', 'alumni', 'suspended');
CREATE TYPE public.vertical_kind AS ENUM ('technical', 'non-technical');

CREATE TABLE public.members (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid UNIQUE,
  member_code text NOT NULL UNIQUE,
  full_name text NOT NULL,
  photo_url text,
  designation text NOT NULL DEFAULT 'Member',
  joining_date date NOT NULL DEFAULT CURRENT_DATE,
  status public.member_status NOT NULL DEFAULT 'active',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.members TO authenticated;
GRANT ALL ON public.members TO service_role;
ALTER TABLE public.members ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.member_private_data (
  member_id uuid PRIMARY KEY REFERENCES public.members(id) ON DELETE CASCADE,
  email text NOT NULL UNIQUE,
  usn text NOT NULL UNIQUE,
  phone text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.member_private_data TO authenticated;
GRANT ALL ON public.member_private_data TO service_role;
ALTER TABLE public.member_private_data ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.profiles (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  member_id uuid NOT NULL UNIQUE REFERENCES public.members(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT ON public.profiles TO authenticated;
GRANT ALL ON public.profiles TO service_role;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.verticals (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug text NOT NULL UNIQUE,
  name text NOT NULL UNIQUE,
  kind public.vertical_kind NOT NULL,
  description text NOT NULL DEFAULT '',
  featured_projects jsonb NOT NULL DEFAULT '[]'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.verticals TO authenticated;
GRANT ALL ON public.verticals TO service_role;
ALTER TABLE public.verticals ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.member_verticals (
  member_id uuid NOT NULL REFERENCES public.members(id) ON DELETE CASCADE,
  vertical_id uuid NOT NULL REFERENCES public.verticals(id) ON DELETE CASCADE,
  is_primary boolean NOT NULL DEFAULT false,
  is_lead boolean NOT NULL DEFAULT false,
  assigned_at date NOT NULL DEFAULT CURRENT_DATE,
  PRIMARY KEY (member_id, vertical_id)
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.member_verticals TO authenticated;
GRANT ALL ON public.member_verticals TO service_role;
ALTER TABLE public.member_verticals ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.roles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL UNIQUE,
  level smallint NOT NULL UNIQUE CHECK (level BETWEEN 1 AND 5),
  description text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.roles TO authenticated;
GRANT ALL ON public.roles TO service_role;
ALTER TABLE public.roles ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.permissions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  resource text NOT NULL,
  action text NOT NULL,
  label text NOT NULL,
  UNIQUE (resource, action)
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.permissions TO authenticated;
GRANT ALL ON public.permissions TO service_role;
ALTER TABLE public.permissions ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.role_permissions (
  role_id uuid NOT NULL REFERENCES public.roles(id) ON DELETE CASCADE,
  permission_id uuid NOT NULL REFERENCES public.permissions(id) ON DELETE CASCADE,
  granted boolean NOT NULL DEFAULT false,
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (role_id, permission_id)
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.role_permissions TO authenticated;
GRANT ALL ON public.role_permissions TO service_role;
ALTER TABLE public.role_permissions ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.user_roles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role_id uuid NOT NULL REFERENCES public.roles(id) ON DELETE CASCADE,
  assigned_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, role_id)
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.user_roles TO authenticated;
GRANT ALL ON public.user_roles TO service_role;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id uuid,
  table_name text NOT NULL,
  record_id text,
  action text NOT NULL,
  before_data jsonb,
  after_data jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT ON public.audit_logs TO authenticated;
GRANT ALL ON public.audit_logs TO service_role;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.announcements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  body text NOT NULL,
  is_published boolean NOT NULL DEFAULT true,
  published_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.announcements TO authenticated;
GRANT ALL ON public.announcements TO service_role;
ALTER TABLE public.announcements ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.club_content (
  content_key text PRIMARY KEY,
  title text NOT NULL,
  body text NOT NULL,
  sort_order smallint NOT NULL DEFAULT 0,
  updated_at timestamptz NOT NULL DEFAULT now(),
  updated_by uuid
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.club_content TO authenticated;
GRANT ALL ON public.club_content TO service_role;
ALTER TABLE public.club_content ENABLE ROW LEVEL SECURITY;

CREATE INDEX members_status_idx ON public.members (status);
CREATE INDEX members_user_id_idx ON public.members (user_id);
CREATE INDEX member_private_data_email_idx ON public.member_private_data (lower(email));
CREATE INDEX member_verticals_vertical_member_idx ON public.member_verticals (vertical_id, member_id);
CREATE INDEX user_roles_user_id_idx ON public.user_roles (user_id);
CREATE INDEX user_roles_role_id_idx ON public.user_roles (role_id);
CREATE INDEX role_permissions_permission_id_idx ON public.role_permissions (permission_id);
CREATE INDEX audit_logs_created_at_idx ON public.audit_logs (created_at DESC);
CREATE INDEX audit_logs_actor_id_idx ON public.audit_logs (actor_id, created_at DESC);
CREATE INDEX announcements_published_idx ON public.announcements (is_published, published_at DESC);

CREATE OR REPLACE FUNCTION public.has_permission(_user_id uuid, _resource text, _action text)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.user_roles ur
    JOIN public.role_permissions rp ON rp.role_id = ur.role_id
    JOIN public.permissions p ON p.id = rp.permission_id
    WHERE ur.user_id = _user_id
      AND p.resource = _resource
      AND p.action = _action
      AND rp.granted
  );
$$;
REVOKE EXECUTE ON FUNCTION public.has_permission(uuid, text, text) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.has_permission(uuid, text, text) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.capture_admin_audit_log()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  old_row jsonb;
  new_row jsonb;
  row_id text;
BEGIN
  IF TG_OP <> 'INSERT' THEN old_row := to_jsonb(OLD); END IF;
  IF TG_OP <> 'DELETE' THEN new_row := to_jsonb(NEW); END IF;
  row_id := COALESCE(
    new_row ->> 'id', new_row ->> 'member_id', new_row ->> 'content_key',
    old_row ->> 'id', old_row ->> 'member_id', old_row ->> 'content_key'
  );
  INSERT INTO public.audit_logs (actor_id, table_name, record_id, action, before_data, after_data)
  VALUES (auth.uid(), TG_TABLE_NAME, row_id, TG_OP, old_row, new_row);
  IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.link_member_to_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  linked_member_id uuid;
  default_role_id uuid;
BEGIN
  IF TG_OP = 'UPDATE' AND NEW.email IS NOT DISTINCT FROM OLD.email THEN
    RETURN NEW;
  END IF;

  SELECT m.id INTO linked_member_id
  FROM public.members m
  JOIN public.member_private_data d ON d.member_id = m.id
  WHERE lower(d.email) = lower(NEW.email)
    AND m.status = 'active'
  LIMIT 1;

  IF linked_member_id IS NULL THEN
    RETURN NEW;
  END IF;

  UPDATE public.members SET user_id = NEW.id WHERE id = linked_member_id;
  INSERT INTO public.profiles (user_id, member_id)
  VALUES (NEW.id, linked_member_id)
  ON CONFLICT (user_id) DO UPDATE SET member_id = EXCLUDED.member_id;

  SELECT id INTO default_role_id FROM public.roles WHERE name = 'Member';
  IF default_role_id IS NOT NULL THEN
    INSERT INTO public.user_roles (user_id, role_id)
    VALUES (NEW.id, default_role_id)
    ON CONFLICT (user_id, role_id) DO NOTHING;
  END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.unlink_member_from_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE public.members SET user_id = NULL WHERE user_id = OLD.id;
  RETURN OLD;
END;
$$;

CREATE TRIGGER members_audit AFTER INSERT OR UPDATE OR DELETE ON public.members
FOR EACH ROW EXECUTE FUNCTION public.capture_admin_audit_log();
CREATE TRIGGER member_private_data_audit AFTER INSERT OR UPDATE OR DELETE ON public.member_private_data
FOR EACH ROW EXECUTE FUNCTION public.capture_admin_audit_log();
CREATE TRIGGER verticals_audit AFTER INSERT OR UPDATE OR DELETE ON public.verticals
FOR EACH ROW EXECUTE FUNCTION public.capture_admin_audit_log();
CREATE TRIGGER member_verticals_audit AFTER INSERT OR UPDATE OR DELETE ON public.member_verticals
FOR EACH ROW EXECUTE FUNCTION public.capture_admin_audit_log();
CREATE TRIGGER role_permissions_audit AFTER INSERT OR UPDATE OR DELETE ON public.role_permissions
FOR EACH ROW EXECUTE FUNCTION public.capture_admin_audit_log();
CREATE TRIGGER user_roles_audit AFTER INSERT OR UPDATE OR DELETE ON public.user_roles
FOR EACH ROW EXECUTE FUNCTION public.capture_admin_audit_log();
CREATE TRIGGER announcements_audit AFTER INSERT OR UPDATE OR DELETE ON public.announcements
FOR EACH ROW EXECUTE FUNCTION public.capture_admin_audit_log();
CREATE TRIGGER club_content_audit AFTER INSERT OR UPDATE OR DELETE ON public.club_content
FOR EACH ROW EXECUTE FUNCTION public.capture_admin_audit_log();
CREATE TRIGGER auth_user_member_link AFTER INSERT OR UPDATE ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.link_member_to_auth_user();
CREATE TRIGGER auth_user_member_unlink AFTER DELETE ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.unlink_member_from_auth_user();

INSERT INTO public.roles (name, level, description) VALUES
  ('Founder', 1, 'Full club administration'),
  ('Club Head', 2, 'Club-wide coordination and approvals'),
  ('Core Team', 3, 'Vertical operations and member support'),
  ('Jr. Core', 4, 'Project and event coordination'),
  ('Member', 5, 'Active club member');

INSERT INTO public.permissions (resource, action, label) VALUES
  ('members', 'view', 'View member directory'),
  ('members', 'edit', 'Create and edit member records'),
  ('members', 'approve', 'Approve member changes'),
  ('members', 'award', 'Award contribution credits'),
  ('verticals', 'view', 'View verticals and projects'),
  ('verticals', 'edit', 'Edit verticals and projects'),
  ('roles', 'view', 'View roles and permissions'),
  ('roles', 'edit', 'Manage roles and permissions'),
  ('audit_logs', 'view', 'View the audit history'),
  ('announcements', 'view', 'View announcements'),
  ('announcements', 'edit', 'Publish and edit announcements'),
  ('club_content', 'view', 'View club information'),
  ('club_content', 'edit', 'Edit club information'),
  ('settings', 'view', 'View club settings'),
  ('settings', 'edit', 'Edit club settings');

INSERT INTO public.role_permissions (role_id, permission_id, granted)
SELECT r.id, p.id,
  CASE
    WHEN r.name = 'Founder' THEN true
    WHEN r.name = 'Club Head' AND (p.resource = 'members' AND p.action IN ('view', 'edit', 'approve') OR p.resource = 'verticals' AND p.action IN ('view', 'edit') OR p.resource = 'roles' AND p.action = 'view' OR p.resource = 'audit_logs' AND p.action = 'view' OR p.resource = 'announcements' AND p.action IN ('view', 'edit') OR p.resource = 'club_content' AND p.action IN ('view', 'edit') OR p.resource = 'settings' AND p.action = 'view') THEN true
    WHEN r.name = 'Core Team' AND (p.resource = 'members' AND p.action = 'view' OR p.resource = 'verticals' AND p.action IN ('view', 'edit') OR p.resource = 'roles' AND p.action = 'view' OR p.resource = 'announcements' AND p.action IN ('view', 'edit') OR p.resource = 'club_content' AND p.action IN ('view', 'edit')) THEN true
    WHEN r.name = 'Jr. Core' AND (p.resource = 'members' AND p.action = 'view' OR p.resource = 'verticals' AND p.action = 'view' OR p.resource = 'roles' AND p.action = 'view' OR p.resource = 'announcements' AND p.action = 'view' OR p.resource = 'club_content' AND p.action = 'view') THEN true
    WHEN r.name = 'Member' AND (p.resource = 'members' AND p.action = 'view' OR p.resource = 'verticals' AND p.action = 'view' OR p.resource = 'announcements' AND p.action = 'view' OR p.resource = 'club_content' AND p.action = 'view') THEN true
    ELSE false
  END
FROM public.roles r
CROSS JOIN public.permissions p;

INSERT INTO public.verticals (slug, name, kind, description, featured_projects) VALUES
  ('embedded-hardware', 'Embedded & Hardware', 'technical', 'Prototype real-world devices, circuit boards, and connected systems.', '["Autonomous sensor node", "Compact rover platform"]'::jsonb),
  ('software', 'Software', 'technical', 'Build the software foundations that connect Elektra projects.', '["Member workspace", "Robotics control console"]'::jsonb),
  ('ai-ml', 'AI/ML', 'technical', 'Explore machine intelligence through practical, responsible experiments.', '["Vision-based sorting", "Predictive maintenance model"]'::jsonb),
  ('robotics', 'Robotics', 'technical', 'Bring software, hardware, and autonomy together in working robots.', '["Indoor navigation bot", "Pick-and-place prototype"]'::jsonb),
  ('design-media', 'Design & Media', 'non-technical', 'Shape clear, thoughtful experiences and tell the story of our work.', '["Project identity system", "Build-log series"]'::jsonb),
  ('management-outreach', 'Management & Outreach', 'non-technical', 'Create the partnerships, events, and operations that help the club grow.', '["Open lab showcase", "Community workshop series"]'::jsonb);

INSERT INTO public.members (member_code, full_name, designation, joining_date, status) VALUES
  ('ELK-001', 'Aarav Kapoor', 'Founder', '2022-08-15', 'active'),
  ('ELK-002', 'Mira Iyer', 'Club Head', '2023-08-10', 'active'),
  ('ELK-003', 'Kian Shah', 'Member', '2025-08-18', 'active'),
  ('ELK-004', 'Rhea Menon', 'Core Team', '2023-09-04', 'active'),
  ('ELK-005', 'Vihaan Rao', 'Jr. Core', '2024-08-12', 'active'),
  ('ELK-006', 'Diya Soman', 'Core Team', '2023-08-21', 'active'),
  ('ELK-007', 'Ayaan Desai', 'Member', '2024-09-02', 'active'),
  ('ELK-008', 'Tara Krishnan', 'Member', '2024-08-26', 'active'),
  ('ELK-009', 'Kabir Bhat', 'Member', '2025-08-11', 'active'),
  ('ELK-010', 'Anaya Kulkarni', 'Member', '2025-08-19', 'active'),
  ('ELK-011', 'Zoya Nair', 'Core Team', '2023-08-17', 'active'),
  ('ELK-012', 'Arnav Joshi', 'Jr. Core', '2024-08-28', 'active'),
  ('ELK-013', 'Ira Thomas', 'Member', '2025-08-13', 'active'),
  ('ELK-014', 'Neel Khanna', 'Member', '2025-08-20', 'active'),
  ('ELK-015', 'Sana Patel', 'Member', '2024-09-09', 'inactive'),
  ('ELK-016', 'Yash Shetty', 'Jr. Core', '2024-08-14', 'suspended'),
  ('ELK-017', 'Meera Pai', 'Member', '2025-08-25', 'active'),
  ('ELK-018', 'Dev Malhotra', 'Core Team', '2023-08-16', 'active'),
  ('ELK-019', 'Avni Shah', 'Jr. Core', '2024-08-22', 'active'),
  ('ELK-020', 'Rohan Bhatia', 'Member', '2025-08-12', 'active'),
  ('ELK-021', 'Nila George', 'Member', '2025-08-27', 'active'),
  ('ELK-022', 'Ishaan Verma', 'Core Team', '2023-08-30', 'active'),
  ('ELK-023', 'Sia Fernandes', 'Jr. Core', '2024-08-29', 'active'),
  ('ELK-024', 'Reyansh Pillai', 'Member', '2025-08-15', 'active'),
  ('ELK-025', 'Tia Mukherjee', 'Member', '2025-08-21', 'active'),
  ('ELK-026', 'Aditya Rao', 'Member', '2025-08-08', 'active'),
  ('ELK-027', 'Myra Suresh', 'Jr. Core', '2024-08-19', 'alumni'),
  ('ELK-028', 'Nikhil Reddy', 'Member', '2025-08-18', 'active'),
  ('ELK-029', 'Aditi Nambiar', 'Member', '2025-08-23', 'active'),
  ('ELK-030', 'Veer Anand', 'Member', '2025-08-25', 'active');

INSERT INTO public.member_private_data (member_id, email, usn, phone)
SELECT m.id,
  CASE m.member_code
    WHEN 'ELK-001' THEN 'founder@elektra.demo'
    WHEN 'ELK-002' THEN 'core@elektra.demo'
    WHEN 'ELK-003' THEN 'member@elektra.demo'
    ELSE lower(replace(m.member_code, '-', '')) || '@elektra.demo'
  END,
  'DEMO-26-' || lpad(substring(m.member_code from 5), 3, '0'),
  '000000' || lpad(substring(m.member_code from 5), 4, '0')
FROM public.members m;

INSERT INTO public.member_verticals (member_id, vertical_id, is_primary, is_lead)
SELECT m.id, v.id, true,
  m.member_code IN ('ELK-001', 'ELK-002', 'ELK-004', 'ELK-005', 'ELK-011', 'ELK-018', 'ELK-019', 'ELK-022', 'ELK-023', 'ELK-027')
FROM (VALUES
  ('ELK-001', 'management-outreach'), ('ELK-002', 'robotics'), ('ELK-003', 'embedded-hardware'), ('ELK-004', 'software'), ('ELK-005', 'ai-ml'),
  ('ELK-006', 'embedded-hardware'), ('ELK-007', 'embedded-hardware'), ('ELK-008', 'embedded-hardware'), ('ELK-009', 'embedded-hardware'),
  ('ELK-010', 'software'), ('ELK-011', 'software'), ('ELK-012', 'software'), ('ELK-013', 'software'),
  ('ELK-014', 'ai-ml'), ('ELK-015', 'ai-ml'), ('ELK-016', 'ai-ml'), ('ELK-017', 'ai-ml'),
  ('ELK-018', 'robotics'), ('ELK-019', 'robotics'), ('ELK-020', 'robotics'), ('ELK-021', 'robotics'),
  ('ELK-022', 'design-media'), ('ELK-023', 'design-media'), ('ELK-024', 'design-media'), ('ELK-025', 'design-media'), ('ELK-026', 'design-media'),
  ('ELK-027', 'management-outreach'), ('ELK-028', 'management-outreach'), ('ELK-029', 'management-outreach'), ('ELK-030', 'management-outreach')
) AS assignments(member_code, vertical_slug)
JOIN public.members m ON m.member_code = assignments.member_code
JOIN public.verticals v ON v.slug = assignments.vertical_slug;

INSERT INTO public.announcements (title, body, published_at) VALUES
  ('Open lab evening', 'Bring a project idea or a question. The workshop is open to every active member.', now() + interval '2 days'),
  ('Robotics build review', 'The robotics team will share its navigation prototype and next milestones.', now() + interval '4 days'),
  ('Design handoff', 'Media and design drafts are ready for a quick member review.', now() - interval '1 day');

INSERT INTO public.club_content (content_key, title, body, sort_order) VALUES
  ('about', 'About Elektra', 'A robotics and technology community at RVCE, building practical systems through collaboration and hands-on learning.', 1),
  ('vision', 'Vision', 'Make ambitious engineering feel possible through curiosity, care, and steady craft.', 2),
  ('mission', 'Mission', 'Give members a transparent path to learn, contribute, and ship meaningful work together.', 3),
  ('affiliation', 'RVCE + WIRIN', 'Connected to the RVCE community and WIRIN.', 4),
  ('faculty-advisors', 'Faculty advisors', 'Faculty Advisor · RVCE', 5),
  ('founders', 'Founders', 'Aarav Kapoor · Founder', 6);

CREATE POLICY members_select_club_data ON public.members
FOR SELECT TO authenticated
USING (
  status = 'active'
  OR user_id = (select auth.uid())
  OR (select public.has_permission((select auth.uid()), 'members', 'view'))
);
CREATE POLICY members_insert_admin ON public.members
FOR INSERT TO authenticated
WITH CHECK ((select public.has_permission((select auth.uid()), 'members', 'edit')));
CREATE POLICY members_update_admin ON public.members
FOR UPDATE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'members', 'edit')))
WITH CHECK ((select public.has_permission((select auth.uid()), 'members', 'edit')));
CREATE POLICY members_delete_admin ON public.members
FOR DELETE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'members', 'edit')));

CREATE POLICY member_private_data_admin_read ON public.member_private_data
FOR SELECT TO authenticated
USING ((select public.has_permission((select auth.uid()), 'members', 'edit')));
CREATE POLICY member_private_data_admin_insert ON public.member_private_data
FOR INSERT TO authenticated
WITH CHECK ((select public.has_permission((select auth.uid()), 'members', 'edit')));
CREATE POLICY member_private_data_admin_update ON public.member_private_data
FOR UPDATE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'members', 'edit')))
WITH CHECK ((select public.has_permission((select auth.uid()), 'members', 'edit')));
CREATE POLICY member_private_data_admin_delete ON public.member_private_data
FOR DELETE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'members', 'edit')));

CREATE POLICY profiles_read_own_or_admin ON public.profiles
FOR SELECT TO authenticated
USING (
  user_id = (select auth.uid())
  OR (select public.has_permission((select auth.uid()), 'members', 'view'))
);

CREATE POLICY verticals_read_authenticated ON public.verticals
FOR SELECT TO authenticated USING (true);
CREATE POLICY verticals_insert_admin ON public.verticals
FOR INSERT TO authenticated
WITH CHECK ((select public.has_permission((select auth.uid()), 'verticals', 'edit')));
CREATE POLICY verticals_update_admin ON public.verticals
FOR UPDATE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'verticals', 'edit')))
WITH CHECK ((select public.has_permission((select auth.uid()), 'verticals', 'edit')));
CREATE POLICY verticals_delete_admin ON public.verticals
FOR DELETE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'verticals', 'edit')));

CREATE POLICY member_verticals_read_authenticated ON public.member_verticals
FOR SELECT TO authenticated USING (true);
CREATE POLICY member_verticals_insert_admin ON public.member_verticals
FOR INSERT TO authenticated
WITH CHECK ((select public.has_permission((select auth.uid()), 'verticals', 'edit')));
CREATE POLICY member_verticals_update_admin ON public.member_verticals
FOR UPDATE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'verticals', 'edit')))
WITH CHECK ((select public.has_permission((select auth.uid()), 'verticals', 'edit')));
CREATE POLICY member_verticals_delete_admin ON public.member_verticals
FOR DELETE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'verticals', 'edit')));

CREATE POLICY roles_read_authenticated ON public.roles
FOR SELECT TO authenticated USING (true);
CREATE POLICY roles_insert_admin ON public.roles
FOR INSERT TO authenticated
WITH CHECK ((select public.has_permission((select auth.uid()), 'roles', 'edit')));
CREATE POLICY roles_update_admin ON public.roles
FOR UPDATE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'roles', 'edit')))
WITH CHECK ((select public.has_permission((select auth.uid()), 'roles', 'edit')));
CREATE POLICY roles_delete_admin ON public.roles
FOR DELETE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'roles', 'edit')));

CREATE POLICY permissions_read_admin ON public.permissions
FOR SELECT TO authenticated
USING ((select public.has_permission((select auth.uid()), 'roles', 'view')));
CREATE POLICY permissions_insert_admin ON public.permissions
FOR INSERT TO authenticated
WITH CHECK ((select public.has_permission((select auth.uid()), 'roles', 'edit')));
CREATE POLICY permissions_update_admin ON public.permissions
FOR UPDATE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'roles', 'edit')))
WITH CHECK ((select public.has_permission((select auth.uid()), 'roles', 'edit')));
CREATE POLICY permissions_delete_admin ON public.permissions
FOR DELETE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'roles', 'edit')));

CREATE POLICY role_permissions_read_admin ON public.role_permissions
FOR SELECT TO authenticated
USING ((select public.has_permission((select auth.uid()), 'roles', 'view')));
CREATE POLICY role_permissions_insert_admin ON public.role_permissions
FOR INSERT TO authenticated
WITH CHECK ((select public.has_permission((select auth.uid()), 'roles', 'edit')));
CREATE POLICY role_permissions_update_admin ON public.role_permissions
FOR UPDATE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'roles', 'edit')))
WITH CHECK ((select public.has_permission((select auth.uid()), 'roles', 'edit')));
CREATE POLICY role_permissions_delete_admin ON public.role_permissions
FOR DELETE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'roles', 'edit')));

CREATE POLICY user_roles_read_own_or_admin ON public.user_roles
FOR SELECT TO authenticated
USING (
  user_id = (select auth.uid())
  OR (select public.has_permission((select auth.uid()), 'roles', 'view'))
);
CREATE POLICY user_roles_insert_admin ON public.user_roles
FOR INSERT TO authenticated
WITH CHECK ((select public.has_permission((select auth.uid()), 'roles', 'edit')));
CREATE POLICY user_roles_update_admin ON public.user_roles
FOR UPDATE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'roles', 'edit')))
WITH CHECK ((select public.has_permission((select auth.uid()), 'roles', 'edit')));
CREATE POLICY user_roles_delete_admin ON public.user_roles
FOR DELETE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'roles', 'edit')));

CREATE POLICY audit_logs_read_admin ON public.audit_logs
FOR SELECT TO authenticated
USING ((select public.has_permission((select auth.uid()), 'audit_logs', 'view')));

CREATE POLICY announcements_read_published ON public.announcements
FOR SELECT TO authenticated
USING (
  is_published
  OR (select public.has_permission((select auth.uid()), 'announcements', 'edit'))
);
CREATE POLICY announcements_insert_admin ON public.announcements
FOR INSERT TO authenticated
WITH CHECK ((select public.has_permission((select auth.uid()), 'announcements', 'edit')));
CREATE POLICY announcements_update_admin ON public.announcements
FOR UPDATE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'announcements', 'edit')))
WITH CHECK ((select public.has_permission((select auth.uid()), 'announcements', 'edit')));
CREATE POLICY announcements_delete_admin ON public.announcements
FOR DELETE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'announcements', 'edit')));

CREATE POLICY club_content_read_authenticated ON public.club_content
FOR SELECT TO authenticated USING (true);
CREATE POLICY club_content_insert_admin ON public.club_content
FOR INSERT TO authenticated
WITH CHECK ((select public.has_permission((select auth.uid()), 'club_content', 'edit')));
CREATE POLICY club_content_update_admin ON public.club_content
FOR UPDATE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'club_content', 'edit')))
WITH CHECK ((select public.has_permission((select auth.uid()), 'club_content', 'edit')));
CREATE POLICY club_content_delete_admin ON public.club_content
FOR DELETE TO authenticated
USING ((select public.has_permission((select auth.uid()), 'club_content', 'edit')));

COMMENT ON TABLE public.members IS 'Club directory. Credit balances are deliberately not stored here.';
COMMENT ON TABLE public.member_private_data IS 'Restricted contact details and USN; only members with member edit permission can read these fields.';
COMMENT ON TABLE public.profiles IS 'Links authenticated accounts to pre-created club members.';
COMMENT ON TABLE public.user_roles IS 'Role assignments are stored separately from profile and member records.';