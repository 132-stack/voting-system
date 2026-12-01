CREATE TABLE IF NOT EXISTS public.imaginova_votes (
  zone_id integer PRIMARY KEY CHECK (zone_id BETWEEN 1 AND 5),
  vote_count integer NOT NULL DEFAULT 0 CHECK (vote_count >= 0)
);

INSERT INTO public.imaginova_votes (zone_id, vote_count)
VALUES (1, 0), (2, 0), (3, 0), (4, 0), (5, 0)
ON CONFLICT (zone_id) DO NOTHING;

ALTER TABLE public.imaginova_votes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public can read vote totals"
  ON public.imaginova_votes;

CREATE POLICY "Public can read vote totals"
  ON public.imaginova_votes
  FOR SELECT
  TO anon
  USING (true);

REVOKE ALL ON TABLE public.imaginova_votes FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA public TO anon;
GRANT SELECT ON TABLE public.imaginova_votes TO anon;

CREATE OR REPLACE FUNCTION public.increment_imaginova_vote(zone_number integer)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF zone_number IS NULL OR zone_number < 1 OR zone_number > 5 THEN
    RAISE EXCEPTION 'Invalid zone';
  END IF;

  UPDATE public.imaginova_votes
  SET vote_count = vote_count + 1
  WHERE zone_id = zone_number;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Vote counter does not exist';
  END IF;
END;
$function$;

REVOKE ALL ON FUNCTION public.increment_imaginova_vote(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.increment_imaginova_vote(integer) TO anon;

DO $block$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'imaginova_votes'
  ) THEN
    ALTER PUBLICATION supabase_realtime
      ADD TABLE public.imaginova_votes;
  END IF;
END;
$block$;
