-- Name similarity for duplicate warnings
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- AlterTable
ALTER TABLE "places" ADD COLUMN "client_request_id" UUID;

-- CreateIndex
CREATE UNIQUE INDEX "places_created_by_id_client_request_id_key" ON "places"("created_by_id", "client_request_id");

-- Initial categories. The list can change later without an app release.
INSERT INTO "categories" ("id", "name", "slug", "icon_key", "sort_order") VALUES
  (gen_random_uuid(), 'Ăn uống', 'food-drink', 'restaurant', 10),
  (gen_random_uuid(), 'Quán cà phê', 'cafe', 'local_cafe', 20),
  (gen_random_uuid(), 'Du lịch & tham quan', 'attraction', 'attractions', 30),
  (gen_random_uuid(), 'Giải trí', 'entertainment', 'theater_comedy', 40),
  (gen_random_uuid(), 'Học tập & làm việc', 'study-workspace', 'menu_book', 50),
  (gen_random_uuid(), 'Mua sắm', 'shopping', 'shopping_bag', 60),
  (gen_random_uuid(), 'Địa điểm công cộng', 'public-place', 'park', 70),
  (gen_random_uuid(), 'Khác', 'other', 'place', 80)
ON CONFLICT ("slug") DO NOTHING;
