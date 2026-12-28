-- The words of a place's name and address without accents, punctuation or case,
-- each with a space in front, so that LIKE '% word%' finds the start of a word.
-- Matches normalizeName() in src/places/normalize-name.ts.
CREATE FUNCTION "place_search_text"(normalized_name text, address text)
RETURNS text
LANGUAGE sql IMMUTABLE PARALLEL SAFE
RETURN ' ' || normalized_name || ' ' || regexp_replace(
  replace(
    lower(regexp_replace(normalize(address, NFD), '[\u0300-\u036f]', '', 'g')),
    'đ', 'd'
  ),
  '[\s!-/:-@\[-`{-~]+', ' ', 'g'
);

-- Prisma does not manage indexes on expressions.
CREATE INDEX "places_search_text_idx" ON "places"
  USING gin ("place_search_text"("normalized_name", "address") gin_trgm_ops);
