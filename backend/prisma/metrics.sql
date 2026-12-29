-- Product metrics from docs/17-analytics-and-product-metrics.md.
-- Only installations that agreed to share usage data are counted.

\echo 'Active installations per day'
SELECT created_at::date AS day, count(DISTINCT install_id) AS installations
FROM analytics_events
WHERE created_at > now() - interval '30 days'
GROUP BY 1 ORDER BY 1 DESC;

-- Events are kept for 180 days, so an older first day is no longer known.
\echo 'Installations that came back 7 days after their first day'
WITH days AS (
  SELECT DISTINCT install_id, created_at::date AS day FROM analytics_events
), firsts AS (
  SELECT install_id, min(day) AS first_day FROM days GROUP BY 1
)
SELECT count(*) AS new_installations, count(d.install_id) AS returned
FROM firsts f
LEFT JOIN days d ON d.install_id = f.install_id AND d.day = f.first_day + 7
WHERE f.first_day BETWEEN current_date - 150 AND current_date - 7;

\echo 'Events in the last 7 days'
SELECT name, count(*) AS events, count(DISTINCT install_id) AS installations
FROM analytics_events
WHERE created_at > now() - interval '7 days'
GROUP BY 1 ORDER BY 2 DESC;

\echo 'Most frequent app errors in the last 7 days'
SELECT count(*) AS reports, count(DISTINCT install_id) AS installations,
  max(app_version) AS last_version, type, split_part(stack, E'\n', 1) AS top_frame
FROM error_reports
WHERE created_at > now() - interval '7 days'
GROUP BY type, split_part(stack, E'\n', 1) ORDER BY 1 DESC LIMIT 20;

\echo 'Contributions per week'
SELECT date_trunc('week', created_at)::date AS week, count(*) AS places,
  count(*) FILTER (WHERE status = 'PUBLISHED') AS published
FROM places WHERE deleted_at IS NULL GROUP BY 1 ORDER BY 1 DESC LIMIT 12;
SELECT date_trunc('week', created_at)::date AS week, count(*) AS reviews,
  count(DISTINCT user_id) AS authors
FROM reviews WHERE deleted_at IS NULL GROUP BY 1 ORDER BY 1 DESC LIMIT 12;
