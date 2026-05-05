import { ForbiddenException, Injectable, NotFoundException } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { CreateTutorialDto } from './dto/create-tutorial.dto';
import { UpdateTutorialDto } from './dto/update-tutorial.dto';

@Injectable()
export class ContentService {
  constructor(private readonly dataSource: DataSource) {}

  async getTutorials(query?: string, category?: string) {
    const tokens = this.tokenizeSearch(query);
    const params: unknown[] = [category || null];
    const searchSql =
      tokens.length === 0
        ? 'TRUE'
        : tokens
            .map((t) => {
              params.push(this.escapeLikePattern(t));
              const i = params.length;
              return `(
          t.title ILIKE '%' || $${i}::text || '%' ESCAPE '\\'
          OR COALESCE(t.description, '') ILIKE '%' || $${i}::text || '%' ESCAPE '\\'
          OR COALESCE(t.slug, '') ILIKE '%' || $${i}::text || '%' ESCAPE '\\'
          OR COALESCE(u.full_name, '') ILIKE '%' || $${i}::text || '%' ESCAPE '\\'
          OR COALESCE(u.username, '') ILIKE '%' || $${i}::text || '%' ESCAPE '\\'
          OR EXISTS (
            SELECT 1 FROM tutorial_steps ts_kw
            WHERE ts_kw.tutorial_id = t.id
              AND (
                COALESCE(ts_kw.title, '') ILIKE '%' || $${i}::text || '%' ESCAPE '\\'
                OR COALESCE(ts_kw.content, '') ILIKE '%' || $${i}::text || '%' ESCAPE '\\'
              )
          )
        )`;
            })
            .join(' AND ');

    return this.dataSource.query(
      `
      SELECT
        t.id,
        t.title,
        t.slug,
        t.category,
        t.description,
        t.thumbnail_url AS "thumbnailUrl",
        t.difficulty_level AS "difficultyLevel",
        t.created_by AS "createdBy",
        t.created_at AS "createdAt",
        t.updated_at AS "updatedAt",
        COALESCE(u.full_name, 'Unknown') AS "authorName",
        COALESCE(u.username, '') AS "authorUsername",
        COALESCE(u.avatar_url, '') AS "authorAvatarUrl",
        COUNT(DISTINCT ts.id)::int AS "stepCount",
        COUNT(DISTINCT tr.id)::int AS "reviewCount",
        COALESCE(ROUND(AVG(tr.rating)::numeric, 1), 0) AS "averageRating"
      FROM tutorials t
      LEFT JOIN users u ON u.id = t.created_by
      LEFT JOIN tutorial_steps ts ON ts.tutorial_id = t.id
      LEFT JOIN tutorial_reviews tr ON tr.tutorial_id = t.id
      WHERE
        ($1::text IS NULL OR t.category = $1)
        AND (${searchSql})
      GROUP BY t.id, u.full_name, u.username, u.avatar_url
      ORDER BY t.created_at DESC
    `,
      params,
    );
  }

  async getTutorialById(id: string, userId: string | null) {
    const tutorialRows = await this.dataSource.query(
      `
      SELECT
        t.id,
        t.title,
        t.slug,
        t.category,
        t.description,
        t.thumbnail_url AS "thumbnailUrl",
        t.difficulty_level AS "difficultyLevel",
        t.created_by AS "createdBy",
        t.created_at AS "createdAt",
        t.updated_at AS "updatedAt",
        COALESCE(u.full_name, 'Unknown') AS "authorName",
        COALESCE(u.username, '') AS "authorUsername",
        COALESCE(u.avatar_url, '') AS "authorAvatarUrl",
        COUNT(DISTINCT ts.id)::int AS "stepCount",
        COUNT(DISTINCT tr.id)::int AS "reviewCount",
        COALESCE(ROUND(AVG(tr.rating)::numeric, 1), 0) AS "averageRating",
        CASE
          WHEN $2::uuid IS NULL THEN FALSE
          ELSE EXISTS (
            SELECT 1 FROM tutorial_favorites tf
            WHERE tf.tutorial_id = t.id AND tf.user_id = $2::uuid
          )
        END AS "isFavorite"
      FROM tutorials t
      LEFT JOIN users u ON u.id = t.created_by
      LEFT JOIN tutorial_steps ts ON ts.tutorial_id = t.id
      LEFT JOIN tutorial_reviews tr ON tr.tutorial_id = t.id
      WHERE t.id = $1
      GROUP BY t.id, u.full_name, u.username, u.avatar_url
      `,
      [id, userId],
    );
    if (tutorialRows.length === 0) return null;

    const steps = await this.dataSource.query(
      `
      SELECT
        id,
        step_order AS "stepOrder",
        title,
        content,
        image_url AS "imageUrl"
      FROM tutorial_steps
      WHERE tutorial_id = $1
      ORDER BY step_order ASC
      `,
      [id],
    );

    const materials = await this.dataSource.query(
      `
      SELECT
        id,
        name,
        quantity,
        note
      FROM materials
      WHERE tutorial_id = $1
      ORDER BY created_at ASC
      `,
      [id],
    );

    return {
      ...tutorialRows[0],
      steps,
      materials,
    };
  }

  async getTutorialReviews(id: string) {
    return this.dataSource.query(
      `
      SELECT
        tr.id,
        tr.user_id AS "userId",
        u.full_name AS "userName",
        u.avatar_url AS "userAvatarUrl",
        tr.rating,
        tr.comment AS content,
        tr.created_at AS "createdAt"
      FROM tutorial_reviews tr
      JOIN users u ON u.id = tr.user_id
      WHERE tr.tutorial_id = $1
      ORDER BY tr.created_at DESC
      `,
      [id],
    );
  }

  async getArtworksFeed(userId: string | null, query?: string) {
    const tokens = this.tokenizeSearch(query);
    const params: unknown[] = [userId];
    const searchSql =
      tokens.length === 0
        ? 'TRUE'
        : tokens
            .map((t) => {
              params.push(this.escapeLikePattern(t));
              const i = params.length;
              return `(
          a.title ILIKE '%' || $${i}::text || '%' ESCAPE '\\'
          OR COALESCE(a.description, '') ILIKE '%' || $${i}::text || '%' ESCAPE '\\'
          OR COALESCE(u.full_name, '') ILIKE '%' || $${i}::text || '%' ESCAPE '\\'
          OR COALESCE(u.username, '') ILIKE '%' || $${i}::text || '%' ESCAPE '\\'
        )`;
            })
            .join(' AND ');

    return this.dataSource.query(
      `
      SELECT
        a.id,
        a.user_id AS "userId",
        a.title,
        a.description,
        a.image_url AS "imageUrl",
        a.source_type AS "sourceType",
        a.is_public AS "isPublic",
        a.created_at AS "createdAt",
        a.updated_at AS "updatedAt",
        u.full_name AS "authorName",
        COALESCE(u.username, '') AS "authorUsername",
        COALESCE(u.avatar_url, '') AS "authorAvatarUrl",
        COUNT(al.user_id)::int AS "likeCount",
        CASE
          WHEN $1::uuid IS NULL THEN FALSE
          ELSE EXISTS (
            SELECT 1 FROM artwork_likes al2
            WHERE al2.artwork_id = a.id AND al2.user_id = $1::uuid
          )
        END AS "isLiked"
      FROM artworks a
      JOIN users u ON u.id = a.user_id
      LEFT JOIN artwork_likes al ON al.artwork_id = a.id
      WHERE
        a.is_public = TRUE
        AND (${searchSql})
      GROUP BY a.id, u.full_name, u.username, u.avatar_url
      ORDER BY a.created_at DESC
    `,
      params,
    );
  }

  async getArtworkById(artworkId: string, userId: string | null) {
    const rows = await this.dataSource.query(
      `
      SELECT
        a.id,
        a.user_id AS "userId",
        a.title,
        a.description,
        a.image_url AS "imageUrl",
        a.source_type AS "sourceType",
        a.is_public AS "isPublic",
        a.created_at AS "createdAt",
        a.updated_at AS "updatedAt",
        u.full_name AS "authorName",
        COALESCE(u.username, '') AS "authorUsername",
        COALESCE(u.avatar_url, '') AS "authorAvatarUrl",
        COUNT(al.user_id)::int AS "likeCount",
        CASE
          WHEN $2::uuid IS NULL THEN FALSE
          ELSE EXISTS (
            SELECT 1 FROM artwork_likes al2
            WHERE al2.artwork_id = a.id AND al2.user_id = $2::uuid
          )
        END AS "isLiked"
      FROM artworks a
      JOIN users u ON u.id = a.user_id
      LEFT JOIN artwork_likes al ON al.artwork_id = a.id
      WHERE a.id = $1 AND a.is_public = TRUE
      GROUP BY a.id, u.full_name, u.username, u.avatar_url
      `,
      [artworkId, userId],
    );
    return rows.length ? rows[0] : null;
  }

  async getMyArtworks(userId: string) {
    return this.dataSource.query(
      `
      SELECT
        a.id,
        a.user_id AS "userId",
        a.title,
        a.description,
        a.image_url AS "imageUrl",
        a.source_type AS "sourceType",
        a.is_public AS "isPublic",
        a.created_at AS "createdAt",
        a.updated_at AS "updatedAt",
        u.full_name AS "authorName",
        COALESCE(u.username, '') AS "authorUsername",
        COALESCE(u.avatar_url, '') AS "authorAvatarUrl",
        COUNT(al.user_id)::int AS "likeCount",
        EXISTS (
          SELECT 1 FROM artwork_likes al2
          WHERE al2.artwork_id = a.id AND al2.user_id = $1
        ) AS "isLiked"
      FROM artworks a
      JOIN users u ON u.id = a.user_id
      LEFT JOIN artwork_likes al ON al.artwork_id = a.id
      WHERE a.user_id = $1
      GROUP BY a.id, u.full_name, u.username, u.avatar_url
      ORDER BY a.created_at DESC
      `,
      [userId],
    );
  }

  async getLikedArtworks(userId: string) {
    return this.dataSource.query(
      `
      SELECT
        a.id,
        a.user_id AS "userId",
        a.title,
        a.description,
        a.image_url AS "imageUrl",
        a.source_type AS "sourceType",
        a.is_public AS "isPublic",
        a.created_at AS "createdAt",
        a.updated_at AS "updatedAt",
        u.full_name AS "authorName",
        COALESCE(u.username, '') AS "authorUsername",
        COALESCE(u.avatar_url, '') AS "authorAvatarUrl",
        COUNT(allikes.user_id)::int AS "likeCount",
        MAX(liked.created_at) AS "likedAt",
        TRUE AS "isLiked"
      FROM artwork_likes liked
      JOIN artworks a ON a.id = liked.artwork_id
      JOIN users u ON u.id = a.user_id
      LEFT JOIN artwork_likes allikes ON allikes.artwork_id = a.id
      WHERE liked.user_id = $1
      GROUP BY a.id, u.full_name, u.username, u.avatar_url
      ORDER BY "likedAt" DESC
      `,
      [userId],
    );
  }

  async getFavoriteTutorials(userId: string) {
    return this.dataSource.query(
      `
      SELECT
        t.id,
        t.title,
        t.slug,
        t.category,
        t.description,
        t.thumbnail_url AS "thumbnailUrl",
        t.difficulty_level AS "difficultyLevel",
        t.created_by AS "createdBy",
        t.created_at AS "createdAt",
        t.updated_at AS "updatedAt",
        COALESCE(u.full_name, 'Unknown') AS "authorName",
        COALESCE(u.username, '') AS "authorUsername",
        COALESCE(u.avatar_url, '') AS "authorAvatarUrl",
        COUNT(DISTINCT ts.id)::int AS "stepCount",
        COUNT(DISTINCT tr.id)::int AS "reviewCount",
        COALESCE(ROUND(AVG(tr.rating)::numeric, 1), 0) AS "averageRating",
        TRUE AS "isFavorite"
      FROM tutorial_favorites tf
      JOIN tutorials t ON t.id = tf.tutorial_id
      LEFT JOIN users u ON u.id = t.created_by
      LEFT JOIN tutorial_steps ts ON ts.tutorial_id = t.id
      LEFT JOIN tutorial_reviews tr ON tr.tutorial_id = t.id
      WHERE tf.user_id = $1
      GROUP BY t.id, u.full_name, u.username, u.avatar_url, tf.created_at
      ORDER BY tf.created_at DESC
      `,
      [userId],
    );
  }

  async getUserPublicArtworks(userId: string, viewerUserId: string | null) {
    return this.dataSource.query(
      `
      SELECT
        a.id,
        a.user_id AS "userId",
        a.title,
        a.description,
        a.image_url AS "imageUrl",
        a.source_type AS "sourceType",
        a.is_public AS "isPublic",
        a.created_at AS "createdAt",
        a.updated_at AS "updatedAt",
        u.full_name AS "authorName",
        COALESCE(u.username, '') AS "authorUsername",
        COALESCE(u.avatar_url, '') AS "authorAvatarUrl",
        COUNT(al.user_id)::int AS "likeCount",
        CASE
          WHEN $2::uuid IS NULL THEN FALSE
          ELSE EXISTS (
            SELECT 1 FROM artwork_likes al2
            WHERE al2.artwork_id = a.id AND al2.user_id = $2::uuid
          )
        END AS "isLiked"
      FROM artworks a
      JOIN users u ON u.id = a.user_id
      LEFT JOIN artwork_likes al ON al.artwork_id = a.id
      WHERE a.user_id = $1 AND a.is_public = TRUE
      GROUP BY a.id, u.full_name, u.username, u.avatar_url
      ORDER BY a.created_at DESC
      `,
      [userId, viewerUserId],
    );
  }

  async createTutorial(userId: string, dto: CreateTutorialDto) {
    return this.dataSource.transaction(async (manager) => {
      const tutorialRows = await manager.query(
        `
        INSERT INTO tutorials (
          id, title, slug, category, description, thumbnail_url, difficulty_level, created_by, created_at, updated_at
        ) VALUES (
          gen_random_uuid(), $1, $2, $3, $4, $5, $6, $7, NOW(), NOW()
        )
        RETURNING id
        `,
        [
          dto.title.trim(),
          this.toSlug(dto.title),
          dto.category.trim(),
          dto.description.trim(),
          dto.thumbnailUrl?.trim() || null,
          dto.difficultyLevel?.trim() || null,
          userId,
        ],
      );
      const tutorialId = tutorialRows[0].id as string;

      for (let i = 0; i < dto.steps.length; i++) {
        const s = dto.steps[i];
        await manager.query(
          `
          INSERT INTO tutorial_steps (
            id, tutorial_id, step_order, title, content, image_url, created_at, updated_at
          ) VALUES (
            gen_random_uuid(), $1, $2, $3, $4, $5, NOW(), NOW()
          )
          `,
          [tutorialId, i + 1, s.title.trim(), s.content.trim(), s.imageUrl?.trim() || null],
        );
      }

      for (const material of dto.materials ?? []) {
        await manager.query(
          `
          INSERT INTO materials (
            id, tutorial_id, name, quantity, note, created_at, updated_at
          ) VALUES (
            gen_random_uuid(), $1, $2, $3, $4, NOW(), NOW()
          )
          `,
          [
            tutorialId,
            material.name.trim(),
            material.quantity?.trim() || null,
            material.note?.trim() || null,
          ],
        );
      }

      return this.getTutorialById(tutorialId, userId);
    });
  }

  async updateTutorial(userId: string, tutorialId: string, dto: UpdateTutorialDto) {
    return this.dataSource.transaction(async (manager) => {
      const owner = await manager.query(
        `SELECT created_by FROM tutorials WHERE id = $1`,
        [tutorialId],
      );
      if (owner.length === 0) throw new NotFoundException('Tutorial not found');
      if ((owner[0].created_by ?? '').toString() !== userId) {
        throw new ForbiddenException('You can only edit your own tutorial');
      }

      await manager.query(
        `
        UPDATE tutorials
        SET
          title = $2,
          slug = $3,
          category = $4,
          description = $5,
          thumbnail_url = $6,
          difficulty_level = $7,
          updated_at = NOW()
        WHERE id = $1
        `,
        [
          tutorialId,
          dto.title.trim(),
          this.toSlug(dto.title),
          dto.category.trim(),
          dto.description.trim(),
          dto.thumbnailUrl?.trim() || null,
          dto.difficultyLevel?.trim() || null,
        ],
      );

      await manager.query(`DELETE FROM tutorial_steps WHERE tutorial_id = $1`, [tutorialId]);
      for (let i = 0; i < dto.steps.length; i++) {
        const s = dto.steps[i];
        await manager.query(
          `
          INSERT INTO tutorial_steps (
            id, tutorial_id, step_order, title, content, image_url, created_at, updated_at
          ) VALUES (
            gen_random_uuid(), $1, $2, $3, $4, $5, NOW(), NOW()
          )
          `,
          [tutorialId, i + 1, s.title.trim(), s.content.trim(), s.imageUrl?.trim() || null],
        );
      }

      await manager.query(`DELETE FROM materials WHERE tutorial_id = $1`, [tutorialId]);
      for (const material of dto.materials ?? []) {
        await manager.query(
          `
          INSERT INTO materials (
            id, tutorial_id, name, quantity, note, created_at, updated_at
          ) VALUES (
            gen_random_uuid(), $1, $2, $3, $4, NOW(), NOW()
          )
          `,
          [
            tutorialId,
            material.name.trim(),
            material.quantity?.trim() || null,
            material.note?.trim() || null,
          ],
        );
      }

      return this.getTutorialById(tutorialId, userId);
    });
  }

  private toSlug(title: string) {
    const base = title
      .toLowerCase()
      .trim()
      .replace(/[^a-z0-9\s-]/g, '')
      .replace(/\s+/g, '-')
      .replace(/-+/g, '-');
    return `${base || 'tutorial'}-${Date.now()}`;
  }

  /** Whitespace-separated keywords; each must match somewhere (AND). */
  private tokenizeSearch(q?: string): string[] {
    if (q == null || !q.trim()) return [];
    return q
      .trim()
      .split(/\s+/)
      .filter((t) => t.length > 0)
      .slice(0, 12);
  }

  private escapeLikePattern(raw: string): string {
    return raw.replace(/\\/g, '\\\\').replace(/%/g, '\\%').replace(/_/g, '\\_');
  }
}
