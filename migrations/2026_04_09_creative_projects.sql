-- Creative projects (collections): user groups own artworks.
-- Idempotent for PostgreSQL.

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
