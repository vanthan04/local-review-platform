-- Dashes, curly quotes and other punctuation beyond ASCII also separate words,
-- as in normalizeName(). Before this, "8–10 Lê Lợi" was not found by "10 Lê Lợi".
DROP INDEX "places_search_text_idx";

CREATE OR REPLACE FUNCTION "place_search_text"(normalized_name text, address text)
RETURNS text
LANGUAGE sql IMMUTABLE PARALLEL SAFE
RETURN ' ' || normalized_name || ' ' || regexp_replace(
  replace(
    lower(regexp_replace(normalize(address, NFD), '[\u0300-\u036f]', '', 'g')),
    'đ', 'd'
  ),
  '[^[:alnum:]]+', ' ', 'g'
);

CREATE INDEX "places_search_text_idx" ON "places"
  USING gin ("place_search_text"("normalized_name", "address") gin_trgm_ops);
