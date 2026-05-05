-- Database schema for: Ung dung ho tro hoc nghe thuat va sang tao
-- Target DBMS: PostgreSQL

-- Optional: enable UUID generation (PostgreSQL 13+)
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1) USERS
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email VARCHAR(255) NOT NULL UNIQUE,
  username VARCHAR(50) UNIQUE,
  password_hash TEXT NOT NULL,
  full_name VARCHAR(255) NOT NULL,
  avatar_url TEXT,
  bio TEXT,
  role VARCHAR(20) NOT NULL DEFAULT 'user',
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

ALTER TABLE users
  ADD COLUMN IF NOT EXISTS username VARCHAR(50);

CREATE UNIQUE INDEX IF NOT EXISTS uq_users_username
  ON users(username)
  WHERE username IS NOT NULL;

-- 2) TUTORIALS
CREATE TABLE IF NOT EXISTS tutorials (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title VARCHAR(255) NOT NULL,
  slug VARCHAR(255) UNIQUE,
  category VARCHAR(50) NOT NULL,
  description TEXT NOT NULL,
  thumbnail_url TEXT,
  difficulty_level VARCHAR(30),
  created_by UUID,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT fk_tutorials_created_by
    FOREIGN KEY (created_by)
    REFERENCES users(id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
);

-- 3) TUTORIAL_STEPS
CREATE TABLE IF NOT EXISTS tutorial_steps (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tutorial_id UUID NOT NULL,
  step_order INT NOT NULL,
  title VARCHAR(255) NOT NULL,
  content TEXT NOT NULL,
  image_url TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_tutorial_steps_order UNIQUE (tutorial_id, step_order),
  CONSTRAINT fk_tutorial_steps_tutorial
    FOREIGN KEY (tutorial_id)
    REFERENCES tutorials(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
);

-- 4) MATERIALS
CREATE TABLE IF NOT EXISTS materials (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tutorial_id UUID NOT NULL,
  name VARCHAR(255) NOT NULL,
  quantity VARCHAR(100),
  note TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT fk_materials_tutorial
    FOREIGN KEY (tutorial_id)
    REFERENCES tutorials(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
);

-- 5) TUTORIAL_FAVORITES (N-N users <-> tutorials)
CREATE TABLE IF NOT EXISTS tutorial_favorites (
  user_id UUID NOT NULL,
  tutorial_id UUID NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, tutorial_id),
  CONSTRAINT fk_tutorial_favorites_user
    FOREIGN KEY (user_id)
    REFERENCES users(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_tutorial_favorites_tutorial
    FOREIGN KEY (tutorial_id)
    REFERENCES tutorials(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
);

-- 6) TUTORIAL_REVIEWS
CREATE TABLE IF NOT EXISTS tutorial_reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tutorial_id UUID NOT NULL,
  user_id UUID NOT NULL,
  rating INT NOT NULL,
  comment TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT ck_tutorial_reviews_rating CHECK (rating BETWEEN 1 AND 5),
  CONSTRAINT uq_tutorial_reviews_user_tutorial UNIQUE (tutorial_id, user_id),
  CONSTRAINT fk_tutorial_reviews_tutorial
    FOREIGN KEY (tutorial_id)
    REFERENCES tutorials(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_tutorial_reviews_user
    FOREIGN KEY (user_id)
    REFERENCES users(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
);

-- 7) ARTWORKS
CREATE TABLE IF NOT EXISTS artworks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL,
  title VARCHAR(255) NOT NULL,
  description TEXT,
  image_url TEXT NOT NULL,
  source_type VARCHAR(20) NOT NULL DEFAULT 'upload',
  is_public BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT fk_artworks_user
    FOREIGN KEY (user_id)
    REFERENCES users(id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
);

-- 8) ARTWORK_LIKES (N-N users <-> artworks)
CREATE TABLE IF NOT EXISTS artwork_likes (
  user_id UUID NOT NULL,
  artwork_id UUID NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, artwork_id),
  CONSTRAINT fk_artwork_likes_user
    FOREIGN KEY (user_id)
    REFERENCES users(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_artwork_likes_artwork
    FOREIGN KEY (artwork_id)
    REFERENCES artworks(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
);

-- 9) ARTWORK_COMMENTS
CREATE TABLE IF NOT EXISTS artwork_comments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  artwork_id UUID NOT NULL,
  user_id UUID NOT NULL,
  content TEXT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT fk_artwork_comments_artwork
    FOREIGN KEY (artwork_id)
    REFERENCES artworks(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_artwork_comments_user
    FOREIGN KEY (user_id)
    REFERENCES users(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
);

-- 10) NOTIFICATIONS
CREATE TABLE IF NOT EXISTS notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  receiver_id UUID NOT NULL,
  actor_id UUID,
  type VARCHAR(50) NOT NULL,
  title VARCHAR(255) NOT NULL,
  message TEXT NOT NULL,
  entity_type VARCHAR(30),
  entity_id UUID,
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT fk_notifications_receiver
    FOREIGN KEY (receiver_id)
    REFERENCES users(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_notifications_actor
    FOREIGN KEY (actor_id)
    REFERENCES users(id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
);

-- Normalize notification constraints for old/new deployments
DO $$
DECLARE
  c RECORD;
BEGIN
  -- Drop old CHECK constraints on notifications to avoid legacy type mismatches.
  FOR c IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'notifications'::regclass
      AND contype = 'c'
  LOOP
    EXECUTE format('ALTER TABLE notifications DROP CONSTRAINT IF EXISTS %I', c.conname);
  END LOOP;

  -- Re-add explicit constraints that support both legacy and current type names.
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

-- 11) CONVERSATIONS
CREATE TABLE IF NOT EXISTS conversations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  type VARCHAR(20) NOT NULL DEFAULT 'direct',
  title VARCHAR(255),
  created_by UUID,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT ck_conversations_type CHECK (type IN ('direct', 'group')),
  CONSTRAINT fk_conversations_created_by
    FOREIGN KEY (created_by)
    REFERENCES users(id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
);

-- 12) CONVERSATION_PARTICIPANTS
CREATE TABLE IF NOT EXISTS conversation_participants (
  conversation_id UUID NOT NULL,
  user_id UUID NOT NULL,
  role VARCHAR(20) NOT NULL DEFAULT 'member',
  joined_at TIMESTAMP NOT NULL DEFAULT NOW(),
  last_read_at TIMESTAMP,
  PRIMARY KEY (conversation_id, user_id),
  CONSTRAINT fk_cp_conversation
    FOREIGN KEY (conversation_id)
    REFERENCES conversations(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_cp_user
    FOREIGN KEY (user_id)
    REFERENCES users(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
);

-- 13) MESSAGES
CREATE TABLE IF NOT EXISTS messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id UUID NOT NULL,
  sender_id UUID,
  content TEXT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT fk_messages_conversation
    FOREIGN KEY (conversation_id)
    REFERENCES conversations(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_messages_sender
    FOREIGN KEY (sender_id)
    REFERENCES users(id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
);

-- =========================================================
-- Recommended indexes
-- =========================================================

-- tutorials
CREATE INDEX IF NOT EXISTS idx_tutorials_category ON tutorials(category);
CREATE INDEX IF NOT EXISTS idx_tutorials_title ON tutorials(title);

-- artworks
CREATE INDEX IF NOT EXISTS idx_artworks_user_created
  ON artworks(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_artworks_public_created
  ON artworks(is_public, created_at DESC);

-- artwork_comments
CREATE INDEX IF NOT EXISTS idx_artwork_comments_artwork_created
  ON artwork_comments(artwork_id, created_at ASC);

-- notifications
CREATE INDEX IF NOT EXISTS idx_notifications_receiver_read_created
  ON notifications(receiver_id, is_read, created_at DESC);

-- chat
CREATE INDEX IF NOT EXISTS idx_cp_user ON conversation_participants(user_id);
CREATE INDEX IF NOT EXISTS idx_messages_conversation_created
  ON messages(conversation_id, created_at DESC);

-- challenges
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

CREATE INDEX IF NOT EXISTS idx_art_challenges_deadline ON art_challenges(deadline);
CREATE INDEX IF NOT EXISTS idx_art_challenge_participants_user ON art_challenge_participants(user_id);
CREATE INDEX IF NOT EXISTS idx_art_challenge_submissions_challenge ON art_challenge_submissions(challenge_id);

-- tutorial_steps/materials fast lookup by tutorial
CREATE INDEX IF NOT EXISTS idx_tutorial_steps_tutorial ON tutorial_steps(tutorial_id);
CREATE INDEX IF NOT EXISTS idx_materials_tutorial ON materials(tutorial_id);

-- tutorial_reviews and favorites
CREATE INDEX IF NOT EXISTS idx_tutorial_reviews_tutorial ON tutorial_reviews(tutorial_id);
CREATE INDEX IF NOT EXISTS idx_tutorial_favorites_tutorial ON tutorial_favorites(tutorial_id);

-- Creative projects (user organizes own artworks)
CREATE TABLE IF NOT EXISTS creative_projects (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL,
  title VARCHAR(255) NOT NULL,
  description TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT fk_creative_projects_user
    FOREIGN KEY (user_id)
    REFERENCES users(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
);

CREATE TABLE IF NOT EXISTS creative_project_artworks (
  project_id UUID NOT NULL,
  artwork_id UUID NOT NULL,
  sort_order INT NOT NULL DEFAULT 0,
  added_at TIMESTAMP NOT NULL DEFAULT NOW(),
  PRIMARY KEY (project_id, artwork_id),
  CONSTRAINT fk_cpa_project
    FOREIGN KEY (project_id)
    REFERENCES creative_projects(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_cpa_artwork
    FOREIGN KEY (artwork_id)
    REFERENCES artworks(id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_creative_project_artworks_artwork
  ON creative_project_artworks(artwork_id);

CREATE INDEX IF NOT EXISTS idx_creative_projects_user_updated
  ON creative_projects(user_id, updated_at DESC);

