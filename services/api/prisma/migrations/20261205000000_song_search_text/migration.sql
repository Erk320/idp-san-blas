-- AlterTable
ALTER TABLE "songs" ADD COLUMN     "search_text" TEXT NOT NULL DEFAULT '';

-- Rellena las alabanzas existentes: título, autor y letra sin directivas {…} ni acordes […],
-- en minúsculas y sin tildes (misma regla que src/songs/search-text.ts).
UPDATE "songs" SET "search_text" = trim(regexp_replace(
  translate(
    lower(
      "title" || ' ' || coalesce("author", '') || ' ' ||
      regexp_replace(regexp_replace("content", '\{[^}]*\}', ' ', 'g'), '\[[^\]]*\]', '', 'g')
    ),
    'áàäâãéèëêíìïîóòöôõúùüûñç',
    'aaaaaeeeeiiiiooooouuuunc'
  ),
  '\s+', ' ', 'g'
));
