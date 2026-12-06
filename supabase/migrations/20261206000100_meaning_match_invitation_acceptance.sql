-- Meaning-word matches must remain invitations until the recipient explicitly accepts.
ALTER TABLE public.baladi_meaning_matches
  DROP CONSTRAINT IF EXISTS baladi_meaning_matches_status_check;

ALTER TABLE public.baladi_meaning_matches
  ADD CONSTRAINT baladi_meaning_matches_status_check
  CHECK (status = ANY (ARRAY['pending'::text, 'active'::text, 'completed'::text, 'forfeit'::text, 'cancelled'::text, 'declined'::text, 'expired'::text]));

CREATE OR REPLACE FUNCTION public.baladi_meaning_send_invite(p_user_id uuid, p_opponent_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_match jsonb;
  v_match_id uuid;
BEGIN
  IF p_user_id IS NULL OR p_opponent_id IS NULL OR p_user_id = p_opponent_id THEN
    RAISE EXCEPTION 'شناسه حریف معتبر نیست.';
  END IF;

  IF p_user_id::text < p_opponent_id::text THEN
    PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user_id::text, 71031));
    PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_opponent_id::text, 71031));
  ELSE
    PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_opponent_id::text, 71031));
    PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user_id::text, 71031));
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.baladi_meaning_matches
    WHERE status = 'pending'
      AND ((player_one = p_user_id AND player_two = p_opponent_id)
        OR (player_one = p_opponent_id AND player_two = p_user_id))
  ) THEN
    RAISE EXCEPTION 'برای این بازیکن از قبل یک درخواست بازی در انتظار پاسخ وجود دارد.';
  END IF;

  v_match := public.baladi_meaning_create_match(p_user_id, p_opponent_id);
  v_match_id := (v_match->>'match_id')::uuid;

  UPDATE public.baladi_meaning_matches
  SET status = 'pending',
      active_player_id = NULL,
      turn_started_at = NULL,
      turn_deadline_at = NULL
  WHERE id = v_match_id;

  RETURN jsonb_build_object(
    'match_id', v_match_id,
    'status', 'pending',
    'player_one', p_user_id,
    'player_two', p_opponent_id,
    'created_at', pg_catalog.now()
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.baladi_meaning_accept_invite(p_user_id uuid, p_match_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_match public.baladi_meaning_matches%rowtype;
  v_first_player uuid;
  v_user_active integer;
  v_opponent_active integer;
BEGIN
  SELECT * INTO v_match
  FROM public.baladi_meaning_matches
  WHERE id = p_match_id
  FOR UPDATE;

  IF NOT FOUND OR v_match.status <> 'pending' OR p_user_id <> v_match.player_two THEN
    RAISE EXCEPTION 'این درخواست بازی معتبر یا در انتظار پاسخ نیست.';
  END IF;

  IF v_match.created_at < pg_catalog.now() - interval '24 hours' THEN
    UPDATE public.baladi_meaning_matches SET status = 'expired' WHERE id = p_match_id;
    RETURN jsonb_build_object('ok', false, 'error', 'مهلت این دعوت به پایان رسیده است.');
  END IF;

  IF p_user_id::text < v_match.player_one::text THEN
    PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user_id::text, 71031));
    PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_match.player_one::text, 71031));
  ELSE
    PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_match.player_one::text, 71031));
    PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user_id::text, 71031));
  END IF;

  SELECT count(*) INTO v_user_active
  FROM public.baladi_meaning_matches
  WHERE status = 'active' AND (player_one = p_user_id OR player_two = p_user_id);

  SELECT count(*) INTO v_opponent_active
  FROM public.baladi_meaning_matches
  WHERE status = 'active' AND (player_one = v_match.player_one OR player_two = v_match.player_one);

  IF v_user_active >= 5 OR v_opponent_active >= 5 THEN
    RAISE EXCEPTION 'ظرفیت مسابقه فعال یکی از بازیکنان تکمیل است.';
  END IF;

  SELECT first_player_id INTO v_first_player
  FROM public.baladi_meaning_rounds
  WHERE match_id = p_match_id AND round_no = 1;

  IF v_first_player IS NULL THEN
    RAISE EXCEPTION 'اطلاعات شروع مسابقه کامل نیست.';
  END IF;

  UPDATE public.baladi_meaning_matches
  SET status = 'active',
      active_player_id = v_first_player,
      turn_started_at = NULL,
      turn_deadline_at = pg_catalog.now() + interval '2 hours'
  WHERE id = p_match_id;

  RETURN jsonb_build_object(
    'match_id', p_match_id,
    'status', 'active',
    'active_player_id', v_first_player,
    'turn_deadline_at', pg_catalog.now() + interval '2 hours'
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.baladi_meaning_decline_invite(p_user_id uuid, p_match_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_match public.baladi_meaning_matches%rowtype;
BEGIN
  SELECT * INTO v_match
  FROM public.baladi_meaning_matches
  WHERE id = p_match_id
  FOR UPDATE;

  IF NOT FOUND OR v_match.status <> 'pending' OR p_user_id <> v_match.player_two THEN
    RAISE EXCEPTION 'این درخواست بازی معتبر یا در انتظار پاسخ نیست.';
  END IF;

  UPDATE public.baladi_meaning_matches
  SET status = 'declined',
      active_player_id = NULL,
      turn_started_at = NULL,
      turn_deadline_at = NULL
  WHERE id = p_match_id;

  RETURN jsonb_build_object('match_id', p_match_id, 'status', 'declined');
END;
$function$;

REVOKE ALL ON FUNCTION public.baladi_meaning_send_invite(uuid, uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.baladi_meaning_accept_invite(uuid, uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.baladi_meaning_decline_invite(uuid, uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.baladi_meaning_send_invite(uuid, uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.baladi_meaning_accept_invite(uuid, uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.baladi_meaning_decline_invite(uuid, uuid) TO service_role;
