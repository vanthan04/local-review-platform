-- One unanswered report per user and target
CREATE UNIQUE INDEX "reports_open_reporter_place_key"
  ON "reports" ("reporter_id", "place_id")
  WHERE "status" IN ('OPEN', 'UNDER_REVIEW');
CREATE UNIQUE INDEX "reports_open_reporter_review_key"
  ON "reports" ("reporter_id", "review_id")
  WHERE "status" IN ('OPEN', 'UNDER_REVIEW');

-- One undecided suggestion per user and place
CREATE UNIQUE INDEX "place_edit_suggestions_pending_user_place_key"
  ON "place_edit_suggestions" ("submitted_by_id", "place_id")
  WHERE "status" = 'PENDING';
