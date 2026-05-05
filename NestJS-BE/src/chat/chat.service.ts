import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { DataSource, QueryFailedError } from 'typeorm';
import { RealtimeGateway } from '../realtime/realtime.gateway';

@Injectable()
export class ChatService {
  constructor(
    private readonly dataSource: DataSource,
    private readonly realtimeGateway: RealtimeGateway,
  ) {}

  async getConversations(userId: string) {
    return this.dataSource.query(
      `
      WITH latest AS (
        SELECT DISTINCT ON (m.conversation_id)
          m.conversation_id,
          m.id AS "lastMessageId",
          m.content AS "lastMessageContent",
          m.created_at AS "lastMessageAt",
          m.sender_id AS "lastMessageSenderId"
        FROM messages m
        ORDER BY m.conversation_id, m.created_at DESC
      ),
      unread AS (
        SELECT
          cp.conversation_id,
          COUNT(m.id)::int AS "unreadCount"
        FROM conversation_participants cp
        LEFT JOIN messages m
          ON m.conversation_id = cp.conversation_id
          AND m.sender_id <> cp.user_id
          AND m.created_at > COALESCE(cp.last_read_at, to_timestamp(0))
        WHERE cp.user_id = $1
        GROUP BY cp.conversation_id
      )
      SELECT
        c.id,
        c.type,
        c.title,
        c.created_at AS "createdAt",
        c.updated_at AS "updatedAt",
        l."lastMessageId",
        l."lastMessageContent",
        l."lastMessageAt",
        l."lastMessageSenderId",
        COALESCE(u."unreadCount", 0)::int AS "unreadCount",
        (
          SELECT json_agg(
            json_build_object(
              'userId', cp2.user_id,
              'fullName', COALESCE(u2.full_name, 'Unknown'),
              'username', COALESCE(u2.username, ''),
              'avatarUrl', COALESCE(u2.avatar_url, '')
            )
            ORDER BY cp2.joined_at ASC
          )
          FROM conversation_participants cp2
          LEFT JOIN users u2 ON u2.id = cp2.user_id
          WHERE cp2.conversation_id = c.id
        ) AS participants
      FROM conversation_participants cp
      JOIN conversations c ON c.id = cp.conversation_id
      LEFT JOIN latest l ON l.conversation_id = c.id
      LEFT JOIN unread u ON u.conversation_id = c.id
      WHERE cp.user_id = $1
      ORDER BY COALESCE(l."lastMessageAt", c.updated_at) DESC
      `,
      [userId],
    );
  }

  async createOrGetDirectConversation(
    userId: string,
    targetUserId?: string,
    targetUsername?: string,
  ) {
    try {
      const targetId = (targetUserId ?? '').trim();
      const targetName = (targetUsername ?? '').trim().toLowerCase();
      if (!targetId && !targetName) {
        throw new BadRequestException('targetUserId or targetUsername is required');
      }

      let resolvedTargetUserId = targetId;
      if (!resolvedTargetUserId && targetName) {
        const rows = await this.dataSource.query(
          `SELECT id FROM users WHERE LOWER(username) = $1 LIMIT 1`,
          [targetName],
        );
        if (rows.length === 0) {
          throw new NotFoundException('Target user not found');
        }
        resolvedTargetUserId = (rows[0].id as string) ?? '';
      }

      if (userId === resolvedTargetUserId) {
        throw new ForbiddenException('Cannot create direct conversation with yourself');
      }
      const currentUser = await this.dataSource.query(`SELECT id FROM users WHERE id = $1`, [
        userId,
      ]);
      if (currentUser.length === 0) {
        throw new UnauthorizedException('Current user not found. Please login again.');
      }
      const targetUser = await this.dataSource.query(`SELECT id FROM users WHERE id = $1`, [
        resolvedTargetUserId,
      ]);
      if (targetUser.length === 0) {
        throw new NotFoundException('Target user not found');
      }

      const existed = await this.dataSource.query(
        `
      SELECT c.id
      FROM conversations c
      JOIN conversation_participants cp1 ON cp1.conversation_id = c.id AND cp1.user_id = $1
      JOIN conversation_participants cp2 ON cp2.conversation_id = c.id AND cp2.user_id = $2
      WHERE c.type = 'direct'
      LIMIT 1
        `,
        [userId, resolvedTargetUserId],
      );
      if (existed.length > 0) {
        return this.getConversationById(existed[0].id as string, userId);
      }

      const conversationId = await this.dataSource.transaction(async (manager) => {
        const c = await manager.query(
          `
        INSERT INTO conversations (id, type, title, created_by, created_at, updated_at)
        VALUES (gen_random_uuid(), 'direct', NULL, $1, NOW(), NOW())
        RETURNING id
          `,
          [userId],
        );
        const createdConversationId = c[0].id as string;
        await manager.query(
          `
        INSERT INTO conversation_participants (conversation_id, user_id, role, joined_at, last_read_at)
        VALUES ($1, $2, 'owner', NOW(), NOW()), ($1, $3, 'member', NOW(), NOW())
        `,
          [createdConversationId, userId, resolvedTargetUserId],
        );
        return createdConversationId;
      });
      return this.getConversationById(conversationId, userId);
    } catch (error) {
      const pgCode = (error as QueryFailedError & { code?: string })?.code;
      if (pgCode === '42P01') {
        throw new BadRequestException(
          'Chat tables are missing. Please run the latest SQL schema and restart backend.',
        );
      }
      throw error;
    }
  }

  async getConversationById(conversationId: string, userId: string) {
    const list = await this.dataSource.query(
      `
      SELECT 1
      FROM conversation_participants
      WHERE conversation_id = $1 AND user_id = $2
      `,
      [conversationId, userId],
    );
    if (list.length === 0) throw new ForbiddenException('Not a conversation participant');

    const rows = await this.dataSource.query(
      `
      SELECT
        c.id,
        c.type,
        c.title,
        c.created_at AS "createdAt",
        c.updated_at AS "updatedAt",
        (
          SELECT json_agg(
            json_build_object(
              'userId', cp2.user_id,
              'fullName', COALESCE(u2.full_name, 'Unknown'),
              'username', COALESCE(u2.username, ''),
              'avatarUrl', COALESCE(u2.avatar_url, '')
            )
            ORDER BY cp2.joined_at ASC
          )
          FROM conversation_participants cp2
          LEFT JOIN users u2 ON u2.id = cp2.user_id
          WHERE cp2.conversation_id = c.id
        ) AS participants
      FROM conversations c
      WHERE c.id = $1
      `,
      [conversationId],
    );
    if (rows.length === 0) throw new NotFoundException('Conversation not found');
    return rows[0];
  }

  async getMessages(conversationId: string, userId: string, before?: string, limit = 30) {
    await this.ensureParticipant(conversationId, userId);
    const safeLimit = Math.min(Math.max(limit, 1), 100);
    const rows = await this.dataSource.query(
      `
      SELECT
        m.id,
        m.conversation_id AS "conversationId",
        m.sender_id AS "senderId",
        COALESCE(u.full_name, 'Unknown') AS "senderName",
        COALESCE(u.username, '') AS "senderUsername",
        COALESCE(u.avatar_url, '') AS "senderAvatarUrl",
        m.content,
        m.created_at AS "createdAt"
      FROM messages m
      LEFT JOIN users u ON u.id = m.sender_id
      WHERE
        m.conversation_id = $1
        AND ($3::timestamptz IS NULL OR m.created_at < $3::timestamptz)
      ORDER BY m.created_at DESC
      LIMIT $2
      `,
      [conversationId, safeLimit, before || null],
    );
    return rows.reverse();
  }

  async sendMessage(conversationId: string, senderId: string, content: string) {
    await this.ensureParticipant(conversationId, senderId);
    const rows = await this.dataSource.query(
      `
      INSERT INTO messages (id, conversation_id, sender_id, content, created_at)
      VALUES (gen_random_uuid(), $1, $2, $3, NOW())
      RETURNING id
      `,
      [conversationId, senderId, content.trim()],
    );
    const messageId = rows[0].id as string;
    const fullRows = await this.dataSource.query(
      `
      SELECT
        m.id,
        m.conversation_id AS "conversationId",
        m.sender_id AS "senderId",
        COALESCE(u.full_name, 'Unknown') AS "senderName",
        COALESCE(u.username, '') AS "senderUsername",
        COALESCE(u.avatar_url, '') AS "senderAvatarUrl",
        m.content,
        m.created_at AS "createdAt"
      FROM messages m
      LEFT JOIN users u ON u.id = m.sender_id
      WHERE m.id = $1
      `,
      [messageId],
    );
    await this.dataSource.query(`UPDATE conversations SET updated_at = NOW() WHERE id = $1`, [
      conversationId,
    ]);
    const message = fullRows[0];
    this.realtimeGateway.emitChatMessage(conversationId, message);
    return message;
  }

  async markConversationRead(conversationId: string, userId: string) {
    await this.ensureParticipant(conversationId, userId);
    const rows = await this.dataSource.query(
      `
      UPDATE conversation_participants
      SET last_read_at = NOW()
      WHERE conversation_id = $1 AND user_id = $2
      RETURNING last_read_at AS "readAt"
      `,
      [conversationId, userId],
    );
    this.realtimeGateway.emitChatRead(conversationId, {
      conversationId,
      userId,
      readAt: rows[0]?.readAt ?? null,
    });
    return { updated: true };
  }

  async getReadState(conversationId: string, userId: string) {
    await this.ensureParticipant(conversationId, userId);
    const rows = await this.dataSource.query(
      `
      WITH last_mine AS (
        SELECT MAX(m.created_at) AS "lastMyMessageAt"
        FROM messages m
        WHERE m.conversation_id = $1 AND m.sender_id = $2
      ),
      other_read AS (
        SELECT MAX(cp.last_read_at) AS "otherLastReadAt"
        FROM conversation_participants cp
        WHERE cp.conversation_id = $1 AND cp.user_id <> $2
      )
      SELECT
        lm."lastMyMessageAt",
        orr."otherLastReadAt",
        CASE
          WHEN lm."lastMyMessageAt" IS NULL THEN FALSE
          WHEN orr."otherLastReadAt" IS NULL THEN FALSE
          WHEN orr."otherLastReadAt" >= lm."lastMyMessageAt" THEN TRUE
          ELSE FALSE
        END AS seen
      FROM last_mine lm, other_read orr
      `,
      [conversationId, userId],
    );
    const row = rows[0] ?? {};
    return {
      seen: row.seen === true,
      lastMyMessageAt: row.lastMyMessageAt ?? null,
      otherLastReadAt: row.otherLastReadAt ?? null,
    };
  }

  async ensureParticipant(conversationId: string, userId: string) {
    const rows = await this.dataSource.query(
      `
      SELECT 1
      FROM conversation_participants
      WHERE conversation_id = $1 AND user_id = $2
      `,
      [conversationId, userId],
    );
    if (rows.length === 0) throw new ForbiddenException('Not a conversation participant');
  }
}
