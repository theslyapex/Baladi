CREATE OR REPLACE FUNCTION public.baladi_meaning_create_match(p_user_id uuid, p_opponent_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_match public.baladi_meaning_matches%rowtype;
  v_first uuid;
  v_round smallint;
  v_questions bigint[];
  v_all_questions bigint[];
  v_count integer;
  v_user_active integer;
  v_opponent_active integer;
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

  IF NOT EXISTS (SELECT 1 FROM public.baladi_game_profiles WHERE user_id = p_user_id AND is_suspended = false) THEN
    RAISE EXCEPTION 'حساب بازیکن فعال نیست.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.baladi_game_profiles WHERE user_id = p_opponent_id AND is_suspended = false) THEN
    RAISE EXCEPTION 'حساب حریف فعال نیست.';
  END IF;

  SELECT count(*) INTO v_count
  FROM public.baladi_meaning_questions
  WHERE is_active = true;
  IF v_count < 50 THEN
    RAISE EXCEPTION 'بانک سؤال برای شروع مسابقه کافی نیست.';
  END IF;

  SELECT array_agg(q.id ORDER BY q.random_order)
  INTO v_all_questions
  FROM (
    SELECT id, pg_catalog.random() AS random_order
    FROM public.baladi_meaning_questions
    WHERE is_active = true
    ORDER BY random_order
    LIMIT 50
  ) q;

  IF coalesce(array_length(v_all_questions, 1), 0) <> 50 THEN
    RAISE EXCEPTION 'انتخاب ۵۰ سؤال یکتا برای مسابقه ناموفق بود.';
  END IF;

  SELECT count(*) INTO v_user_active
  FROM public.baladi_meaning_matches
  WHERE status = 'active' AND (player_one = p_user_id OR player_two = p_user_id);
  SELECT count(*) INTO v_opponent_active
  FROM public.baladi_meaning_matches
  WHERE status = 'active' AND (player_one = p_opponent_id OR player_two = p_opponent_id);
  IF v_user_active >= 5 OR v_opponent_active >= 5 THEN
    RAISE EXCEPTION 'ظرفیت مسابقه فعال یکی از بازیکنان تکمیل است.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.baladi_meaning_matches
    WHERE status = 'active'
      AND ((player_one = p_user_id AND player_two = p_opponent_id)
        OR (player_one = p_opponent_id AND player_two = p_user_id))
  ) THEN
    RAISE EXCEPTION 'با این بازیکن مسابقه فعال دارید.';
  END IF;

  v_first := CASE WHEN pg_catalog.random() < 0.5 THEN p_user_id ELSE p_opponent_id END;

  INSERT INTO public.baladi_meaning_matches
    (player_one, player_two, status, current_round, active_player_id, turn_started_at, turn_deadline_at)
  VALUES
    (p_user_id, p_opponent_id, 'active', 1, v_first, pg_catalog.now(), pg_catalog.now() + interval '2 hours')
  RETURNING * INTO v_match;

  FOR v_round IN 1..10 LOOP
    v_questions := v_all_questions[((v_round - 1) * 5 + 1):(v_round * 5)];
    IF coalesce(array_length(v_questions, 1), 0) <> 5 THEN
      RAISE EXCEPTION 'تقسیم سؤال‌های مسابقه ناموفق بود.';
    END IF;

    INSERT INTO public.baladi_meaning_rounds(match_id, round_no, question_ids, first_player_id)
    VALUES (v_match.id, v_round, v_questions, v_first);

    INSERT INTO public.baladi_meaning_turns(match_id, round_no, user_id, status)
    VALUES
      (v_match.id, v_round, p_user_id, 'waiting'),
      (v_match.id, v_round, p_opponent_id, 'waiting');

    v_first := CASE WHEN v_first = p_user_id THEN p_opponent_id ELSE p_user_id END;
  END LOOP;

  RETURN jsonb_build_object(
    'match_id', v_match.id,
    'player_one', v_match.player_one,
    'player_two', v_match.player_two,
    'first_player_id', v_match.active_player_id,
    'current_round', v_match.current_round,
    'turn_deadline_at', v_match.turn_deadline_at,
    'status', v_match.status
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.baladi_meaning_create_match(uuid,uuid) FROM public, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.baladi_meaning_create_match(uuid,uuid) TO service_role;
