-- 0008_realtime_publication.sql
-- CivicLens Phase 3: Enable Realtime strictly on scoped tables.
-- Note: Public feed uses paginated RPC + pull-to-refresh to avoid broadcasting
-- every issue write to all connected clients.

ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
ALTER PUBLICATION supabase_realtime ADD TABLE public.issue_status_history;
