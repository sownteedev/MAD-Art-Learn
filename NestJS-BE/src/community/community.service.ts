import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { DataSource } from 'typeorm';
import { ContentService } from '../content/content.service';
import { RealtimeGateway } from '../realtime/realtime.gateway';
import { CreateChallengeDto } from './dto/create-challenge.dto';
import { SubmitChallengeDto } from './dto/submit-challenge.dto';
import { ScoreSubmissionDto } from './dto/score-submission.dto';
import { CreateCreativeProjectDto } from './dto/create-creative-project.dto';
import { UpdateCreativeProjectDto } from './dto/update-creative-project.dto';

@Injectable()
export class CommunityService {
  constructor(
    private readonly dataSource: DataSource,
    private readonly contentService: ContentService,
    private readonly realtimeGateway: RealtimeGateway,
  ) {}

  private async artworkLikeState(artworkId: string, userId: string) {
    const rows = await this.dataSource.query(
      `
      SELECT COUNT(*)::int AS "likeCount"
      FROM artwork_likes
      WHERE artwork_id = $1
      `,
      [artworkId],
    );
    const likeCount = rows[0]?.likeCount ?? 0;
    const liked = await this.dataSource.query(
      `
      SELECT 1 FROM artwork_likes WHERE artwork_id = $1 AND user_id = $2
      `,
      [artworkId, userId],
    );
    return { likeCount, isLiked: liked.length > 0 };
  }

  private async createNotification(params: {
    receiverId: string;
    actorId: string;
    type: string;
    title: string;
    message: string;
    entityType: string;
    entityId: string;
  }) {
    if (params.receiverId === params.actorId) return;
    const rows = await this.dataSource.query(
      `
      INSERT INTO notifications (
        id, receiver_id, actor_id, type, title, message, entity_type, entity_id, is_read, created_at
      ) VALUES (
        gen_random_uuid(), $1, $2, $3, $4, $5, $6, $7, FALSE, NOW()
      )
      RETURNING id, created_at AS "createdAt"
      `,
      [
        params.receiverId,
        params.actorId,
        params.type,
        params.title,
        params.message,
        params.entityType,
        params.entityId,
      ],
    );
    const createdAt = rows?.[0]?.createdAt ?? new Date().toISOString();
    const id = rows?.[0]?.id;
    this.realtimeGateway.emitNotification(params.receiverId, {
      id,
      receiverId: params.receiverId,
      actorId: params.actorId,
      type: params.type,
      title: params.title,
      message: params.message,
      entityType: params.entityType,
      entityId: params.entityId,
      isRead: false,
      createdAt,
    });
  }

  async likeArtwork(userId: string, artworkId: string) {
    const exists = await this.dataSource.query(
      `SELECT user_id FROM artworks WHERE id = $1 AND is_public = TRUE`,
      [artworkId],
    );
    if (exists.length === 0) {
      throw new NotFoundException('Artwork not found');
    }
    await this.dataSource.query(
      `
      INSERT INTO artwork_likes (user_id, artwork_id, created_at)
      VALUES ($1, $2, NOW())
      ON CONFLICT DO NOTHING
      `,
      [userId, artworkId],
    );
    await this.createNotification({
      receiverId: exists[0].user_id as string,
      actorId: userId,
      type: 'like_artwork',
      title: 'Tác phẩm của bạn có lượt thích mới',
      message: 'Một người dùng vừa thích tác phẩm của bạn.',
      entityType: 'artwork',
      entityId: artworkId,
    });
    const state = await this.artworkLikeState(artworkId, userId);
    this.realtimeGateway.emitArtworkLike(artworkId, { likeCount: state.likeCount });
    return state;
  }

  async unlikeArtwork(userId: string, artworkId: string) {
    await this.dataSource.query(
      `DELETE FROM artwork_likes WHERE user_id = $1 AND artwork_id = $2`,
      [userId, artworkId],
    );
    const exists = await this.dataSource.query(
      `SELECT 1 FROM artworks WHERE id = $1`,
      [artworkId],
    );
    if (exists.length === 0) {
      throw new NotFoundException('Artwork not found');
    }
    const state = await this.artworkLikeState(artworkId, userId);
    this.realtimeGateway.emitArtworkLike(artworkId, { likeCount: state.likeCount });
    return state;
  }

  async getComments(artworkId: string) {
    const art = await this.dataSource.query(
      `SELECT 1 FROM artworks WHERE id = $1 AND is_public = TRUE`,
      [artworkId],
    );
    if (art.length === 0) {
      throw new NotFoundException('Artwork not found');
    }
    return this.dataSource.query(
      `
      SELECT
        c.id,
        c.artwork_id AS "artworkId",
        c.user_id AS "userId",
        u.full_name AS "authorName",
        COALESCE(u.username, '') AS "authorUsername",
        u.avatar_url AS "authorAvatarUrl",
        c.content,
        c.created_at AS "createdAt"
      FROM artwork_comments c
      JOIN users u ON u.id = c.user_id
      WHERE c.artwork_id = $1
      ORDER BY c.created_at ASC
      `,
      [artworkId],
    );
  }

  async postComment(userId: string, artworkId: string, content: string) {
    const art = await this.dataSource.query(
      `SELECT user_id FROM artworks WHERE id = $1 AND is_public = TRUE`,
      [artworkId],
    );
    if (art.length === 0) {
      throw new NotFoundException('Artwork not found');
    }
    const rows = await this.dataSource.query(
      `
      INSERT INTO artwork_comments (id, artwork_id, user_id, content, created_at, updated_at)
      VALUES (gen_random_uuid(), $1, $2, $3, NOW(), NOW())
      RETURNING id
      `,
      [artworkId, userId, content.trim()],
    );
    const commentId = rows[0].id as string;
    await this.createNotification({
      receiverId: art[0].user_id as string,
      actorId: userId,
      type: 'comment_artwork',
      title: 'Tác phẩm của bạn có bình luận mới',
      message: 'Một người dùng vừa bình luận tác phẩm của bạn.',
      entityType: 'artwork',
      entityId: artworkId,
    });
    const full = await this.dataSource.query(
      `
      SELECT
        c.id,
        c.artwork_id AS "artworkId",
        c.user_id AS "userId",
        u.full_name AS "authorName",
        COALESCE(u.username, '') AS "authorUsername",
        u.avatar_url AS "authorAvatarUrl",
        c.content,
        c.created_at AS "createdAt"
      FROM artwork_comments c
      JOIN users u ON u.id = c.user_id
      WHERE c.id = $1
      `,
      [commentId],
    );
    const created = full[0];
    this.realtimeGateway.emitArtworkComment(artworkId, created);
    return created;
  }

  async deleteComment(userId: string, commentId: string) {
    const res = await this.dataSource.query(
      `
      DELETE FROM artwork_comments
      WHERE id = $1 AND user_id = $2
      RETURNING id
      `,
      [commentId, userId],
    );
    if (res.length === 0) {
      const exists = await this.dataSource.query(
        `SELECT user_id FROM artwork_comments WHERE id = $1`,
        [commentId],
      );
      if (exists.length === 0) {
        throw new NotFoundException('Comment not found');
      }
      throw new ForbiddenException('You can only delete your own comments');
    }
    return { deleted: true };
  }

  async addFavorite(userId: string, tutorialId: string) {
    const t = await this.dataSource.query(
      `SELECT 1 FROM tutorials WHERE id = $1`,
      [tutorialId],
    );
    if (t.length === 0) {
      throw new NotFoundException('Tutorial not found');
    }
    await this.dataSource.query(
      `
      INSERT INTO tutorial_favorites (user_id, tutorial_id, created_at)
      VALUES ($1, $2, NOW())
      ON CONFLICT DO NOTHING
      `,
      [userId, tutorialId],
    );
    return { isFavorite: true };
  }

  async removeFavorite(userId: string, tutorialId: string) {
    await this.dataSource.query(
      `DELETE FROM tutorial_favorites WHERE user_id = $1 AND tutorial_id = $2`,
      [userId, tutorialId],
    );
    const t = await this.dataSource.query(
      `SELECT 1 FROM tutorials WHERE id = $1`,
      [tutorialId],
    );
    if (t.length === 0) {
      throw new NotFoundException('Tutorial not found');
    }
    return { isFavorite: false };
  }

  async upsertReview(
    userId: string,
    tutorialId: string,
    rating: number,
    comment: string | undefined,
  ) {
    const t = await this.dataSource.query(
      `SELECT title, created_by FROM tutorials WHERE id = $1`,
      [tutorialId],
    );
    if (t.length === 0) {
      throw new NotFoundException('Tutorial not found');
    }
    const existed = await this.dataSource.query(
      `
      SELECT 1
      FROM tutorial_reviews
      WHERE tutorial_id = $1 AND user_id = $2
      `,
      [tutorialId, userId],
    );
    await this.dataSource.query(
      `
      INSERT INTO tutorial_reviews (id, tutorial_id, user_id, rating, comment, created_at, updated_at)
      VALUES (gen_random_uuid(), $1, $2, $3, $4, NOW(), NOW())
      ON CONFLICT (tutorial_id, user_id) DO UPDATE SET
        rating = EXCLUDED.rating,
        comment = EXCLUDED.comment,
        updated_at = NOW()
      `,
      [tutorialId, userId, rating, comment?.trim() || null],
    );
    const tutorialOwnerId = (t[0].created_by as string | null) ?? null;
    if (existed.length === 0 && tutorialOwnerId) {
      await this.createNotification({
        receiverId: tutorialOwnerId,
        actorId: userId,
        type: 'review_tutorial',
        title: 'Bài hướng dẫn của bạn có đánh giá mới',
        message: `Một người dùng vừa đánh giá "${(t[0].title as string) ?? 'bài hướng dẫn'}".`,
        entityType: 'tutorial',
        entityId: tutorialId,
      });
    }
    return this.contentService.getTutorialReviews(tutorialId);
  }

  async createArtwork(
    userId: string,
    payload: {
      title: string;
      description?: string;
      imageUrl: string;
      sourceType?: string;
      isPublic?: boolean;
    },
  ) {
    const rows = await this.dataSource.query(
      `
      INSERT INTO artworks (
        id, user_id, title, description, image_url, source_type, is_public, created_at, updated_at
      ) VALUES (
        gen_random_uuid(), $1, $2, $3, $4, $5, $6, NOW(), NOW()
      )
      RETURNING id
      `,
      [
        userId,
        payload.title.trim(),
        payload.description?.trim() || null,
        payload.imageUrl,
        payload.sourceType?.trim() || 'draw',
        payload.isPublic ?? true,
      ],
    );
    return this.contentService.getArtworkById(rows[0].id as string, userId);
  }

  async deleteArtwork(userId: string, artworkId: string) {
    const rows = await this.dataSource.query(
      `DELETE FROM artworks WHERE id = $1 AND user_id = $2 RETURNING id`,
      [artworkId, userId],
    );
    if (rows.length === 0) {
      const exists = await this.dataSource.query(`SELECT 1 FROM artworks WHERE id = $1`, [
        artworkId,
      ]);
      if (exists.length === 0) throw new NotFoundException('Artwork not found');
      throw new ForbiddenException('You can only delete your own artwork');
    }
    return { deleted: true };
  }

  async adminDeleteArtwork(artworkId: string) {
    await this.dataSource.query(`DELETE FROM artworks WHERE id = $1`, [artworkId]);
    return { deleted: true };
  }

  async getNotifications(userId: string) {
    return this.dataSource.query(
      `
      SELECT
        n.id,
        n.receiver_id AS "receiverId",
        n.actor_id AS "actorId",
        COALESCE(u.full_name, 'System') AS "actorName",
        COALESCE(u.avatar_url, '') AS "actorAvatarUrl",
        n.type,
        n.title,
        n.message,
        n.entity_type AS "entityType",
        n.entity_id AS "entityId",
        n.is_read AS "isRead",
        n.created_at AS "createdAt"
      FROM notifications n
      LEFT JOIN users u ON u.id = n.actor_id
      WHERE n.receiver_id = $1
      ORDER BY n.created_at DESC
      `,
      [userId],
    );
  }

  async markNotificationRead(userId: string, notificationId: string) {
    const updated = await this.dataSource.query(
      `
      UPDATE notifications
      SET is_read = TRUE
      WHERE id = $1 AND receiver_id = $2 AND is_read = FALSE
      RETURNING id
      `,
      [notificationId, userId],
    );
    if (updated.length > 0) {
      this.realtimeGateway.emitNotificationRead(userId, { id: notificationId });
    }
    return { updated: true };
  }

  async markAllNotificationsRead(userId: string) {
    const updated = await this.dataSource.query(
      `
      UPDATE notifications
      SET is_read = TRUE
      WHERE receiver_id = $1 AND is_read = FALSE
      RETURNING id
      `,
      [userId],
    );
    if (updated.length > 0) {
      this.realtimeGateway.emitNotificationReadAll(userId);
    }
    return { updated: true };
  }

  async createChallenge(userId: string, dto: CreateChallengeDto) {
    const deadline = new Date(dto.deadline);
    if (Number.isNaN(deadline.getTime())) {
      throw new NotFoundException('Invalid deadline');
    }
    const rows = await this.dataSource.query(
      `
      INSERT INTO art_challenges (
        id, title, description, criteria, deadline, status, created_by, created_at, updated_at
      ) VALUES (
        gen_random_uuid(), $1, $2, $3, $4, 'open', $5, NOW(), NOW()
      )
      RETURNING id
      `,
      [dto.title.trim(), dto.description.trim(), dto.criteria?.trim() || null, deadline, userId],
    );
    return this.getChallengeById(rows[0].id as string, userId);
  }

  async listChallenges(userId: string | null) {
    return this.dataSource.query(
      `
      SELECT
        c.id,
        c.title,
        c.description,
        c.criteria,
        c.deadline,
        CASE
          WHEN c.deadline < NOW() THEN 'closed'
          ELSE c.status
        END AS status,
        c.created_by AS "createdBy",
        c.created_at AS "createdAt",
        c.updated_at AS "updatedAt",
        COALESCE(u.full_name, 'Unknown') AS "creatorName",
        COALESCE(u.username, '') AS "creatorUsername",
        COALESCE(u.avatar_url, '') AS "creatorAvatarUrl",
        COUNT(DISTINCT p.user_id)::int AS "participantCount",
        COUNT(DISTINCT s.id)::int AS "submissionCount",
        CASE
          WHEN $1::uuid IS NULL THEN FALSE
          ELSE EXISTS (
            SELECT 1 FROM art_challenge_participants p2
            WHERE p2.challenge_id = c.id AND p2.user_id = $1::uuid
          )
        END AS "isAccepted"
      FROM art_challenges c
      LEFT JOIN users u ON u.id = c.created_by
      LEFT JOIN art_challenge_participants p ON p.challenge_id = c.id
      LEFT JOIN art_challenge_submissions s ON s.challenge_id = c.id
      GROUP BY c.id, u.full_name, u.username, u.avatar_url
      ORDER BY c.created_at DESC
      `,
      [userId],
    );
  }

  async getChallengeById(challengeId: string, userId: string | null) {
    const rows = await this.dataSource.query(
      `
      SELECT
        c.id,
        c.title,
        c.description,
        c.criteria,
        c.deadline,
        CASE
          WHEN c.deadline < NOW() THEN 'closed'
          ELSE c.status
        END AS status,
        c.created_by AS "createdBy",
        c.created_at AS "createdAt",
        c.updated_at AS "updatedAt",
        COALESCE(u.full_name, 'Unknown') AS "creatorName",
        COALESCE(u.username, '') AS "creatorUsername",
        COALESCE(u.avatar_url, '') AS "creatorAvatarUrl",
        COUNT(DISTINCT p.user_id)::int AS "participantCount",
        COUNT(DISTINCT s.id)::int AS "submissionCount",
        CASE
          WHEN $2::uuid IS NULL THEN FALSE
          ELSE EXISTS (
            SELECT 1 FROM art_challenge_participants p2
            WHERE p2.challenge_id = c.id AND p2.user_id = $2::uuid
          )
        END AS "isAccepted"
      FROM art_challenges c
      LEFT JOIN users u ON u.id = c.created_by
      LEFT JOIN art_challenge_participants p ON p.challenge_id = c.id
      LEFT JOIN art_challenge_submissions s ON s.challenge_id = c.id
      WHERE c.id = $1
      GROUP BY c.id, u.full_name, u.username, u.avatar_url
      `,
      [challengeId, userId],
    );
    if (rows.length === 0) throw new NotFoundException('Challenge not found');
    const challenge = rows[0];
    const submissions = await this.getChallengeSubmissions(challengeId, userId);
    return { ...challenge, submissions };
  }

  async acceptChallenge(userId: string, challengeId: string) {
    const c = await this.dataSource.query(`SELECT id FROM art_challenges WHERE id = $1`, [challengeId]);
    if (c.length === 0) throw new NotFoundException('Challenge not found');
    await this.dataSource.query(
      `
      INSERT INTO art_challenge_participants (challenge_id, user_id, accepted_at)
      VALUES ($1, $2, NOW())
      ON CONFLICT (challenge_id, user_id) DO NOTHING
      `,
      [challengeId, userId],
    );
    return { accepted: true };
  }

  async submitChallenge(userId: string, challengeId: string, dto: SubmitChallengeDto) {
    const cRows = await this.dataSource.query(
      `SELECT created_by, deadline, status FROM art_challenges WHERE id = $1`,
      [challengeId],
    );
    if (cRows.length === 0) throw new NotFoundException('Challenge not found');
    const challenge = cRows[0];
    if ((challenge.status ?? 'open') !== 'open') {
      throw new ForbiddenException('Challenge is closed');
    }
    const deadline = new Date(challenge.deadline);
    if (deadline.getTime() < Date.now()) {
      throw new ForbiddenException('Deadline passed. Submissions are closed.');
    }
    const accepted = await this.dataSource.query(
      `
      SELECT 1 FROM art_challenge_participants
      WHERE challenge_id = $1 AND user_id = $2
      `,
      [challengeId, userId],
    );
    if (accepted.length === 0) {
      throw new ForbiddenException('Accept challenge first');
    }
    const art = await this.dataSource.query(
      `SELECT id FROM artworks WHERE id = $1 AND user_id = $2`,
      [dto.artworkId, userId],
    );
    if (art.length === 0) {
      throw new ForbiddenException('Artwork must belong to participant');
    }
    await this.dataSource.query(
      `
      INSERT INTO art_challenge_submissions (
        id, challenge_id, user_id, artwork_id, note, created_at, updated_at
      ) VALUES (
        gen_random_uuid(), $1, $2, $3, $4, NOW(), NOW()
      )
      ON CONFLICT (challenge_id, user_id)
      DO UPDATE SET artwork_id = EXCLUDED.artwork_id, note = EXCLUDED.note, updated_at = NOW()
      `,
      [challengeId, userId, dto.artworkId, dto.note?.trim() || null],
    );
    return this.getChallengeSubmissions(challengeId, userId);
  }

  async getChallengeSubmissions(challengeId: string, _viewerId: string | null) {
    return this.dataSource.query(
      `
      SELECT
        s.id,
        s.challenge_id AS "challengeId",
        s.user_id AS "userId",
        COALESCE(u.full_name, 'Unknown') AS "userName",
        COALESCE(u.username, '') AS "userUsername",
        COALESCE(u.avatar_url, '') AS "userAvatarUrl",
        s.artwork_id AS "artworkId",
        a.image_url AS "artworkImageUrl",
        a.title AS "artworkTitle",
        s.note,
        s.score,
        s.feedback,
        s.scored_by AS "scoredBy",
        s.scored_at AS "scoredAt",
        s.created_at AS "createdAt",
        s.updated_at AS "updatedAt"
      FROM art_challenge_submissions s
      JOIN users u ON u.id = s.user_id
      JOIN artworks a ON a.id = s.artwork_id
      WHERE s.challenge_id = $1
      ORDER BY s.score DESC NULLS LAST, s.updated_at DESC
      `,
      [challengeId],
    );
  }

  async scoreChallengeSubmission(
    ownerId: string,
    challengeId: string,
    submissionId: string,
    dto: ScoreSubmissionDto,
  ) {
    const cRows = await this.dataSource.query(`SELECT created_by FROM art_challenges WHERE id = $1`, [
      challengeId,
    ]);
    if (cRows.length === 0) throw new NotFoundException('Challenge not found');
    if ((cRows[0].created_by ?? '').toString() !== ownerId) {
      throw new ForbiddenException('Only challenge owner can score');
    }
    const rows = await this.dataSource.query(
      `
      UPDATE art_challenge_submissions
      SET score = $3, feedback = $4, scored_by = $5, scored_at = NOW(), updated_at = NOW()
      WHERE id = $1 AND challenge_id = $2
      RETURNING user_id AS "userId"
      `,
      [submissionId, challengeId, dto.score, dto.feedback?.trim() || null, ownerId],
    );
    if (rows.length === 0) throw new NotFoundException('Submission not found');

    // Do not fail scoring if notification schema is older in existing DB.
    try {
      await this.createNotification({
        receiverId: rows[0].userId as string,
        actorId: ownerId,
        type: 'challenge_scored',
        title: 'Bài nộp thử thách đã được chấm điểm',
        message: `Bạn nhận được ${dto.score.toFixed(1)} điểm cho bài nộp.`,
        entityType: 'challenge',
        entityId: challengeId,
      });
    } catch (error) {
      // Backward compatible: some deployed databases may still enforce old
      // notification type/entity constraints and reject the new challenge values.
      // Keep scoring successful and only skip notification in that case.
      // eslint-disable-next-line no-console
      console.warn('Skip challenge score notification:', error);
    }

    return this.getChallengeSubmissions(challengeId, ownerId);
  }

  async listMyCreativeProjects(userId: string) {
    return this.dataSource.query(
      `
      SELECT
        p.id,
        p.title,
        p.description,
        p.created_at AS "createdAt",
        p.updated_at AS "updatedAt",
        (
          SELECT COUNT(*)::int
          FROM creative_project_artworks pa
          WHERE pa.project_id = p.id
        ) AS "artworkCount"
      FROM creative_projects p
      WHERE p.user_id = $1
      ORDER BY p.updated_at DESC
      `,
      [userId],
    );
  }

  async getCreativeProjectDetail(userId: string, projectId: string) {
    const proj = await this.dataSource.query(
      `
      SELECT
        p.id,
        p.title,
        p.description,
        p.created_at AS "createdAt",
        p.updated_at AS "updatedAt"
      FROM creative_projects p
      WHERE p.id = $1 AND p.user_id = $2
      `,
      [projectId, userId],
    );
    if (proj.length === 0) return null;

    const artworks = await this.dataSource.query(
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
          WHERE al2.artwork_id = a.id AND al2.user_id = $2
        ) AS "isLiked",
        pa.sort_order AS "sortOrder",
        pa.added_at AS "addedAt"
      FROM creative_project_artworks pa
      JOIN artworks a ON a.id = pa.artwork_id
      JOIN users u ON u.id = a.user_id
      LEFT JOIN artwork_likes al ON al.artwork_id = a.id
      WHERE pa.project_id = $1
      GROUP BY a.id, u.full_name, u.username, u.avatar_url, pa.sort_order, pa.added_at
      ORDER BY pa.sort_order ASC, pa.added_at ASC
      `,
      [projectId, userId],
    );

    return { ...proj[0], artworks };
  }

  async createCreativeProject(userId: string, dto: CreateCreativeProjectDto) {
    const rows = await this.dataSource.query(
      `
      INSERT INTO creative_projects (
        id, user_id, title, description, created_at, updated_at
      ) VALUES (
        gen_random_uuid(), $1, $2, $3, NOW(), NOW()
      )
      RETURNING id
      `,
      [userId, dto.title.trim(), dto.description?.trim() || null],
    );
    const detail = await this.getCreativeProjectDetail(userId, rows[0].id as string);
    if (!detail) throw new NotFoundException('Project not found');
    return detail;
  }

  async updateCreativeProject(
    userId: string,
    projectId: string,
    dto: UpdateCreativeProjectDto,
  ) {
    if (dto.title === undefined && dto.description === undefined) {
      throw new BadRequestException('No fields to update');
    }
    const cur = await this.dataSource.query(
      `SELECT id FROM creative_projects WHERE id = $1 AND user_id = $2`,
      [projectId, userId],
    );
    if (cur.length === 0) throw new NotFoundException('Project not found');

    const parts: string[] = [];
    const vals: unknown[] = [];
    let n = 1;
    if (dto.title !== undefined) {
      parts.push(`title = $${n++}`);
      vals.push(dto.title.trim());
    }
    if (dto.description !== undefined) {
      parts.push(`description = $${n++}`);
      vals.push(dto.description.trim() || null);
    }
    parts.push('updated_at = NOW()');
    const idParam = n;
    const userParam = n + 1;
    vals.push(projectId, userId);
    await this.dataSource.query(
      `UPDATE creative_projects SET ${parts.join(', ')} WHERE id = $${idParam} AND user_id = $${userParam}`,
      vals,
    );
    const detail = await this.getCreativeProjectDetail(userId, projectId);
    if (!detail) throw new NotFoundException('Project not found');
    return detail;
  }

  async deleteCreativeProject(userId: string, projectId: string) {
    const rows = await this.dataSource.query(
      `DELETE FROM creative_projects WHERE id = $1 AND user_id = $2 RETURNING id`,
      [projectId, userId],
    );
    if (rows.length === 0) throw new NotFoundException('Project not found');
    return { deleted: true };
  }

  async listArtworksAvailableForProject(userId: string, projectId: string) {
    const own = await this.dataSource.query(
      `SELECT 1 FROM creative_projects WHERE id = $1 AND user_id = $2`,
      [projectId, userId],
    );
    if (own.length === 0) throw new NotFoundException('Project not found');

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
          WHERE al2.artwork_id = a.id AND al2.user_id = $1::uuid
        ) AS "isLiked"
      FROM artworks a
      JOIN users u ON u.id = a.user_id
      LEFT JOIN artwork_likes al ON al.artwork_id = a.id
      WHERE a.user_id = $1::uuid
        AND NOT EXISTS (
          SELECT 1 FROM creative_project_artworks cpa WHERE cpa.artwork_id = a.id
        )
      GROUP BY a.id, u.full_name, u.username, u.avatar_url
      ORDER BY a.created_at DESC
      `,
      [userId],
    );
  }

  async addArtworkToCreativeProject(
    userId: string,
    projectId: string,
    artworkId: string,
  ) {
    const proj = await this.dataSource.query(
      `SELECT id FROM creative_projects WHERE id = $1 AND user_id = $2`,
      [projectId, userId],
    );
    if (proj.length === 0) throw new NotFoundException('Project not found');

    const art = await this.dataSource.query(
      `SELECT id FROM artworks WHERE id = $1 AND user_id = $2`,
      [artworkId, userId],
    );
    if (art.length === 0) {
      throw new ForbiddenException('You can only add your own artworks');
    }

    const existing = await this.dataSource.query(
      `SELECT project_id FROM creative_project_artworks WHERE artwork_id = $1`,
      [artworkId],
    );
    if (existing.length > 0) {
      const pid = (existing[0].project_id ?? '').toString();
      if (pid === projectId) {
        return this.getCreativeProjectDetail(userId, projectId);
      }
      throw new BadRequestException(
        'This artwork is already linked to another project',
      );
    }

    const maxRow = await this.dataSource.query(
      `
      SELECT COALESCE(MAX(sort_order), -1)::int + 1 AS n
      FROM creative_project_artworks
      WHERE project_id = $1
      `,
      [projectId],
    );
    const nextOrder = (maxRow[0]?.n as number) ?? 0;

    await this.dataSource.query(
      `
      INSERT INTO creative_project_artworks (project_id, artwork_id, sort_order, added_at)
      VALUES ($1, $2, $3, NOW())
      `,
      [projectId, artworkId, nextOrder],
    );
    await this.dataSource.query(
      `UPDATE creative_projects SET updated_at = NOW() WHERE id = $1`,
      [projectId],
    );

    const detail = await this.getCreativeProjectDetail(userId, projectId);
    if (!detail) throw new NotFoundException('Project not found');
    return detail;
  }

  async removeArtworkFromCreativeProject(
    userId: string,
    projectId: string,
    artworkId: string,
  ) {
    const proj = await this.dataSource.query(
      `SELECT id FROM creative_projects WHERE id = $1 AND user_id = $2`,
      [projectId, userId],
    );
    if (proj.length === 0) throw new NotFoundException('Project not found');

    const del = await this.dataSource.query(
      `
      DELETE FROM creative_project_artworks
      WHERE project_id = $1 AND artwork_id = $2
      RETURNING artwork_id
      `,
      [projectId, artworkId],
    );
    if (del.length === 0) throw new NotFoundException('Artwork not in this project');

    await this.dataSource.query(
      `UPDATE creative_projects SET updated_at = NOW() WHERE id = $1`,
      [projectId],
    );

    return this.getCreativeProjectDetail(userId, projectId);
  }
}
