-- ============================================================
-- Photography Workflow App — Supabase Migration v1.0
-- ============================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

CREATE OR REPLACE FUNCTION handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- photographers
CREATE TABLE IF NOT EXISTS public.photographers (
  id                  UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name           TEXT NOT NULL,
  studio_name         TEXT NOT NULL,
  phone               TEXT,
  whatsapp_number     TEXT,
  logo_url            TEXT,
  custom_subdomain    TEXT UNIQUE,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TRIGGER photographers_updated_at BEFORE UPDATE ON public.photographers
  FOR EACH ROW EXECUTE FUNCTION handle_updated_at();
ALTER TABLE public.photographers ENABLE ROW LEVEL SECURITY;
CREATE POLICY "photographer_self_select" ON public.photographers FOR SELECT USING (auth.uid() = id);
CREATE POLICY "photographer_self_insert" ON public.photographers FOR INSERT WITH CHECK (auth.uid() = id);
CREATE POLICY "photographer_self_update" ON public.photographers FOR UPDATE USING (auth.uid() = id);

-- projects
CREATE TYPE public.project_status AS ENUM ('active', 'shared', 'completed', 'archived');
CREATE TABLE IF NOT EXISTS public.projects (
  id                    UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  photographer_id       UUID NOT NULL REFERENCES public.photographers(id) ON DELETE CASCADE,
  name                  TEXT NOT NULL,
  shoot_date            DATE,
  status                public.project_status NOT NULL DEFAULT 'active',
  share_link            TEXT UNIQUE,
  share_pin             TEXT,
  share_expires_at      TIMESTAMPTZ,
  client_name           TEXT,
  client_phone          TEXT,
  client_email          TEXT,
  selection_limit       INT NOT NULL DEFAULT 0,
  is_download_disabled  BOOLEAN NOT NULL DEFAULT FALSE,
  is_blocked            BOOLEAN NOT NULL DEFAULT FALSE,
  photo_count           INT NOT NULL DEFAULT 0,
  selected_count        INT NOT NULL DEFAULT 0,
  created_at            TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_projects_photographer_id ON public.projects(photographer_id);
CREATE INDEX idx_projects_share_link ON public.projects(share_link) WHERE share_link IS NOT NULL;
CREATE TRIGGER projects_updated_at BEFORE UPDATE ON public.projects
  FOR EACH ROW EXECUTE FUNCTION handle_updated_at();
ALTER TABLE public.projects ENABLE ROW LEVEL SECURITY;
CREATE POLICY "photographer_own_projects" ON public.projects FOR ALL
  USING (photographer_id = auth.uid()) WITH CHECK (photographer_id = auth.uid());
CREATE POLICY "client_read_shared_project" ON public.projects FOR SELECT
  USING (auth.role() = 'anon' AND share_link IS NOT NULL AND is_blocked = FALSE
    AND (share_expires_at IS NULL OR share_expires_at > NOW()));

-- folders
CREATE TABLE IF NOT EXISTS public.folders (
  id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  project_id    UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
  name          TEXT NOT NULL,
  sort_order    INT NOT NULL DEFAULT 0,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_folders_project_id ON public.folders(project_id);
CREATE TRIGGER folders_updated_at BEFORE UPDATE ON public.folders
  FOR EACH ROW EXECUTE FUNCTION handle_updated_at();
ALTER TABLE public.folders ENABLE ROW LEVEL SECURITY;
CREATE POLICY "photographer_own_folders" ON public.folders FOR ALL
  USING (project_id IN (SELECT id FROM public.projects WHERE photographer_id = auth.uid()))
  WITH CHECK (project_id IN (SELECT id FROM public.projects WHERE photographer_id = auth.uid()));
CREATE POLICY "client_read_folders" ON public.folders FOR SELECT
  USING (auth.role() = 'anon' AND project_id IN (
    SELECT id FROM public.projects WHERE share_link IS NOT NULL AND is_blocked = FALSE
      AND (share_expires_at IS NULL OR share_expires_at > NOW())));

-- photos
CREATE TABLE IF NOT EXISTS public.photos (
  id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  project_id      UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
  folder_id       UUID REFERENCES public.folders(id) ON DELETE SET NULL,
  original_url    TEXT NOT NULL,
  preview_url     TEXT NOT NULL,
  thumbnail_url   TEXT NOT NULL,
  filename        TEXT NOT NULL,
  file_size_bytes BIGINT,
  width           INT,
  height          INT,
  is_selected     BOOLEAN NOT NULL DEFAULT FALSE,
  is_important    BOOLEAN NOT NULL DEFAULT FALSE,
  sort_order      INT NOT NULL DEFAULT 0,
  uploaded_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_photos_project_id ON public.photos(project_id);
CREATE INDEX idx_photos_folder_id ON public.photos(folder_id);
CREATE TRIGGER photos_updated_at BEFORE UPDATE ON public.photos
  FOR EACH ROW EXECUTE FUNCTION handle_updated_at();
ALTER TABLE public.photos ENABLE ROW LEVEL SECURITY;
CREATE POLICY "photographer_own_photos" ON public.photos FOR ALL
  USING (project_id IN (SELECT id FROM public.projects WHERE photographer_id = auth.uid()))
  WITH CHECK (project_id IN (SELECT id FROM public.projects WHERE photographer_id = auth.uid()));
CREATE POLICY "client_read_photos" ON public.photos FOR SELECT
  USING (auth.role() = 'anon' AND project_id IN (
    SELECT id FROM public.projects WHERE share_link IS NOT NULL AND is_blocked = FALSE
      AND (share_expires_at IS NULL OR share_expires_at > NOW())));

-- selections
CREATE TABLE IF NOT EXISTS public.selections (
  id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  project_id      UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
  photo_id        UUID NOT NULL REFERENCES public.photos(id) ON DELETE CASCADE,
  is_important    BOOLEAN NOT NULL DEFAULT FALSE,
  selected_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT unique_selection UNIQUE (project_id, photo_id)
);
CREATE INDEX idx_selections_project_id ON public.selections(project_id);
ALTER TABLE public.selections ENABLE ROW LEVEL SECURITY;
CREATE POLICY "photographer_read_selections" ON public.selections FOR SELECT
  USING (project_id IN (SELECT id FROM public.projects WHERE photographer_id = auth.uid()));
CREATE POLICY "photographer_delete_selections" ON public.selections FOR DELETE
  USING (project_id IN (SELECT id FROM public.projects WHERE photographer_id = auth.uid()));
CREATE POLICY "client_manage_selections" ON public.selections FOR ALL
  USING (auth.role() = 'anon' AND project_id IN (
    SELECT id FROM public.projects WHERE share_link IS NOT NULL AND is_blocked = FALSE
      AND (share_expires_at IS NULL OR share_expires_at > NOW())))
  WITH CHECK (auth.role() = 'anon' AND project_id IN (
    SELECT id FROM public.projects WHERE share_link IS NOT NULL AND is_blocked = FALSE
      AND (share_expires_at IS NULL OR share_expires_at > NOW())));

-- albums
CREATE TABLE IF NOT EXISTS public.albums (
  id                    UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  project_id            UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
  photographer_id       UUID NOT NULL REFERENCES public.photographers(id) ON DELETE CASCADE,
  title                 TEXT NOT NULL,
  music_url             TEXT,
  is_download_enabled   BOOLEAN NOT NULL DEFAULT FALSE,
  is_password_protected BOOLEAN NOT NULL DEFAULT FALSE,
  password              TEXT,
  slideshow_interval_sec INT NOT NULL DEFAULT 3,
  created_at            TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT albums_project_unique UNIQUE (project_id)
);
CREATE TRIGGER albums_updated_at BEFORE UPDATE ON public.albums
  FOR EACH ROW EXECUTE FUNCTION handle_updated_at();
ALTER TABLE public.albums ENABLE ROW LEVEL SECURITY;
CREATE POLICY "photographer_own_albums" ON public.albums FOR ALL
  USING (photographer_id = auth.uid()) WITH CHECK (photographer_id = auth.uid());

-- Sync triggers
CREATE OR REPLACE FUNCTION sync_photo_count() RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    UPDATE public.projects SET photo_count = photo_count + 1 WHERE id = NEW.project_id;
  ELSIF TG_OP = 'DELETE' THEN
    UPDATE public.projects SET photo_count = GREATEST(photo_count - 1, 0) WHERE id = OLD.project_id;
  END IF;
  RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
CREATE TRIGGER photos_sync_count AFTER INSERT OR DELETE ON public.photos
  FOR EACH ROW EXECUTE FUNCTION sync_photo_count();

CREATE OR REPLACE FUNCTION sync_selected_count() RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    UPDATE public.projects SET selected_count = selected_count + 1 WHERE id = NEW.project_id;
  ELSIF TG_OP = 'DELETE' THEN
    UPDATE public.projects SET selected_count = GREATEST(selected_count - 1, 0) WHERE id = OLD.project_id;
  END IF;
  RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
CREATE TRIGGER selections_sync_count AFTER INSERT OR DELETE ON public.selections
  FOR EACH ROW EXECUTE FUNCTION sync_selected_count();

-- generate_share_link function
CREATE OR REPLACE FUNCTION generate_share_link(p_project_id UUID)
RETURNS TABLE(share_link TEXT, share_pin TEXT) AS $$
DECLARE v_link TEXT; v_pin TEXT;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.projects WHERE id = p_project_id AND photographer_id = auth.uid()) THEN
    RAISE EXCEPTION 'Not authorised';
  END IF;
  v_link := encode(gen_random_bytes(18), 'base64');
  v_link := replace(replace(replace(v_link, '+', '-'), '/', '_'), '=', '');
  v_pin  := LPAD(FLOOR(RANDOM() * 1000000)::TEXT, 6, '0');
  UPDATE public.projects SET share_link = v_link, share_pin = v_pin,
    share_expires_at = NOW() + INTERVAL '6 months', status = 'shared', updated_at = NOW()
  WHERE id = p_project_id;
  RETURN QUERY SELECT v_link, v_pin;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- verify_share_pin function
CREATE OR REPLACE FUNCTION verify_share_pin(p_share_link TEXT, p_pin TEXT)
RETURNS UUID AS $$
DECLARE v_project_id UUID;
BEGIN
  SELECT id INTO v_project_id FROM public.projects
  WHERE share_link = p_share_link AND share_pin = p_pin AND is_blocked = FALSE
    AND (share_expires_at IS NULL OR share_expires_at > NOW());
  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'Invalid link, PIN, or gallery has been blocked.';
  END IF;
  RETURN v_project_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- FCM token column for push notifications (Phase 5)
ALTER TABLE public.photographers ADD COLUMN IF NOT EXISTS fcm_token TEXT;
