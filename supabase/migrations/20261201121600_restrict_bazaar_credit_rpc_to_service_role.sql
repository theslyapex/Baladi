REVOKE ALL ON FUNCTION public.baladi_credit_bazaar_purchase(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.baladi_credit_bazaar_purchase(uuid) TO service_role;
