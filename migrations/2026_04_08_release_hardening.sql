-- MAD-Project release hardening migration
-- Safe to run multiple times.

BEGIN;

-- 1) Challenge core tables
CREATE TABLE IF NOT EXISTS art_challenges (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title VARCHAR(255) NOT NULL,
  description TEXT NOT NULL,
  criteria TEXT,
  deadline TIMESTAMP NOT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'open',
  created_by UUID NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT ck_art_challenges_status CHECK (status IN ('open', 'closed')),
  CONSTRAINT fk_art_challenges_creator
    FOREIGN KEY (created_by)
    REFERENCES users(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
);

CREATE TABLE IF NOT EXISTS art_challenge_participants (
  challenge_id UUID NOT NULL,
  user_id UUID NOT NULL,
  accepted_at TIMESTAMP NOT NULL DEFAULT NOW(),
  PRIMARY KEY (challenge_id, user_id),
  CONSTRAINT fk_art_challenge_participants_challenge
    FOREIGN KEY (challenge_id)
    REFERENCES art_challenges(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_art_challenge_participants_user
    FOREIGN KEY (user_id)
    REFERENCES users(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
);

CREATE TABLE IF NOT EXISTS art_challenge_submissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  challenge_id UUID NOT NULL,
  user_id UUID NOT NULL,
  artwork_id UUID NOT NULL,
  note TEXT,
  score NUMERIC(4,2),
  feedback TEXT,
  scored_by UUID,
  scored_at TIMESTAMP,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_art_challenge_one_submission UNIQUE (challenge_id, user_id),
  CONSTRAINT ck_art_challenge_submissions_score CHECK (score IS NULL OR (score >= 0 AND score <= 10)),
  CONSTRAINT fk_art_challenge_submissions_challenge
    FOREIGN KEY (challenge_id)
    REFERENCES art_challenges(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_art_challenge_submissions_user
    FOREIGN KEY (user_id)
    REFERENCES users(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_art_challenge_submissions_artwork
    FOREIGN KEY (artwork_id)
    REFERENCES artworks(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_art_challenge_submissions_scored_by
    FOREIGN KEY (scored_by)
    REFERENCES users(id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_art_challenges_deadline
  ON art_challenges(deadline);
CREATE INDEX IF NOT EXISTS idx_art_challenge_participants_user
  ON art_challenge_participants(user_id);
CREATE INDEX IF NOT EXISTS idx_art_challenge_submissions_challenge
  ON art_challenge_submissions(challenge_id);

-- 2) Notifications constraints normalization (legacy-safe)
DO $$
DECLARE
  c RECORD;
BEGIN
  FOR c IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'notifications'::regclass
      AND contype = 'c'
  LOOP
    EXECUTE format('ALTER TABLE notifications DROP CONSTRAINT IF EXISTS %I', c.conname);
  END LOOP;

  ALTER TABLE notifications
    ADD CONSTRAINT ck_notifications_type CHECK (
      type IN (
        'like_artwork',
        'comment_artwork',
        'review_tutorial',
        'challenge_scored',
        'artwork_like',
        'artwork_comment',
        'tutorial_review'
      )
    );

  ALTER TABLE notifications
    ADD CONSTRAINT ck_notifications_entity_type CHECK (
      entity_type IS NULL OR entity_type IN ('artwork', 'tutorial', 'challenge', 'chat')
    );
END $$;

COMMIT;
