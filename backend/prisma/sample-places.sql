-- Made-up places for trying the map locally. Never run this in production.
INSERT INTO users (id, email, username, display_name, updated_at)
VALUES (gen_random_uuid(), 'sample@example.com', 'sample', 'Dữ liệu mẫu', now())
ON CONFLICT DO NOTHING;

INSERT INTO places (id, name, normalized_name, address, latitude, longitude,
  category_id, created_by_id, status, updated_at)
SELECT gen_random_uuid(), 'Địa điểm mẫu ' || n, 'dia diem mau ' || n,
  'Địa chỉ mẫu ' || n || ', Thành phố Hồ Chí Minh',
  -- Dense in the centre, sparse further out.
  10.7769 + 0.0008 * n * sin(n * 2.4),
  106.7009 + 0.0008 * n * cos(n * 2.4),
  (SELECT id FROM categories ORDER BY sort_order OFFSET n % 8 LIMIT 1),
  (SELECT id FROM users WHERE username = 'sample'), 'PUBLISHED', now()
FROM generate_series(1, 80) AS n
WHERE NOT EXISTS (
  SELECT 1 FROM places
  WHERE created_by_id = (SELECT id FROM users WHERE username = 'sample'));
