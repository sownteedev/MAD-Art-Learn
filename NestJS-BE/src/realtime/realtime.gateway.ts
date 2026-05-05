import {
  ConnectedSocket,
  MessageBody,
  OnGatewayConnection,
  OnGatewayDisconnect,
  SubscribeMessage,
  WebSocketGateway,
  WebSocketServer,
} from '@nestjs/websockets';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { DataSource } from 'typeorm';
import type { Socket } from 'socket.io';
import { Server } from 'socket.io';

type AuthedSocket = Socket & { userId?: string };

@WebSocketGateway({
  namespace: '/realtime',
  cors: { origin: true, credentials: true },
})
export class RealtimeGateway implements OnGatewayConnection, OnGatewayDisconnect {
  @WebSocketServer()
  server!: Server;

  constructor(
    private readonly jwtService: JwtService,
    private readonly configService: ConfigService,
    private readonly dataSource: DataSource,
  ) {}

  async handleConnection(client: AuthedSocket) {
    const token =
      (client.handshake.auth as { token?: string } | undefined)?.token ??
      (client.handshake.query as { token?: string } | undefined)?.token;
    if (!token || typeof token !== 'string') return;

    try {
      const secret = this.configService.get<string>('JWT_SECRET', 'dev_secret');
      const payload = await this.jwtService.verifyAsync<{ sub?: string }>(token, {
        secret,
      });
      const userId = payload?.sub;
      if (!userId) return;
      client.userId = userId;
      client.join(this.userRoom(userId));
    } catch {
      // Treat invalid token as anonymous socket.
    }
  }

  handleDisconnect(_client: AuthedSocket) {
    // No-op
  }

  @SubscribeMessage('artwork:join')
  onJoinArtwork(
    @ConnectedSocket() client: AuthedSocket,
    @MessageBody() body: { artworkId?: string },
  ) {
    const artworkId = (body?.artworkId ?? '').toString().trim();
    if (!artworkId) return { ok: false };
    client.join(this.artworkRoom(artworkId));
    return { ok: true };
  }

  @SubscribeMessage('artwork:leave')
  onLeaveArtwork(
    @ConnectedSocket() client: AuthedSocket,
    @MessageBody() body: { artworkId?: string },
  ) {
    const artworkId = (body?.artworkId ?? '').toString().trim();
    if (!artworkId) return { ok: false };
    client.leave(this.artworkRoom(artworkId));
    return { ok: true };
  }

  @SubscribeMessage('chat:join')
  async onJoinChat(
    @ConnectedSocket() client: AuthedSocket,
    @MessageBody() body: { conversationId?: string },
  ) {
    const conversationId = (body?.conversationId ?? '').toString().trim();
    if (!conversationId || !client.userId) return { ok: false };
    const rows = await this.dataSource.query(
      `
      SELECT 1
      FROM conversation_participants
      WHERE conversation_id = $1 AND user_id = $2
      `,
      [conversationId, client.userId],
    );
    if (rows.length === 0) return { ok: false };
    client.join(this.chatRoom(conversationId));
    return { ok: true };
  }

  @SubscribeMessage('chat:leave')
  onLeaveChat(
    @ConnectedSocket() client: AuthedSocket,
    @MessageBody() body: { conversationId?: string },
  ) {
    const conversationId = (body?.conversationId ?? '').toString().trim();
    if (!conversationId) return { ok: false };
    client.leave(this.chatRoom(conversationId));
    return { ok: true };
  }

  @SubscribeMessage('chat:typing')
  async onTyping(
    @ConnectedSocket() client: AuthedSocket,
    @MessageBody() body: { conversationId?: string; isTyping?: boolean },
  ) {
    const conversationId = (body?.conversationId ?? '').toString().trim();
    if (!conversationId || !client.userId) return { ok: false };
    const rows = await this.dataSource.query(
      `
      SELECT 1
      FROM conversation_participants
      WHERE conversation_id = $1 AND user_id = $2
      `,
      [conversationId, client.userId],
    );
    if (rows.length === 0) return { ok: false };
    client.to(this.chatRoom(conversationId)).emit('chat:typing', {
      conversationId,
      userId: client.userId,
      isTyping: body?.isTyping == true,
    });
    return { ok: true };
  }

  @SubscribeMessage('chat:message:send')
  async onSendMessage(
    @ConnectedSocket() client: AuthedSocket,
    @MessageBody() body: { conversationId?: string; content?: string },
  ) {
    const conversationId = (body?.conversationId ?? '').toString().trim();
    const content = (body?.content ?? '').toString().trim();
    if (!conversationId || !content || !client.userId) {
      return { ok: false, message: 'invalid_payload' };
    }
    const member = await this.dataSource.query(
      `
      SELECT 1
      FROM conversation_participants
      WHERE conversation_id = $1 AND user_id = $2
      `,
      [conversationId, client.userId],
    );
    if (member.length === 0) {
      return { ok: false, message: 'not_participant' };
    }
    const insert = await this.dataSource.query(
      `
      INSERT INTO messages (id, conversation_id, sender_id, content, created_at)
      VALUES (gen_random_uuid(), $1, $2, $3, NOW())
      RETURNING id
      `,
      [conversationId, client.userId, content],
    );
    const messageId = insert[0].id as string;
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
    this.emitChatMessage(conversationId, message);
    return { ok: true, message };
  }

  emitArtworkLike(artworkId: string, payload: { likeCount: number }) {
    this.server.to(this.artworkRoom(artworkId)).emit('artwork:like', {
      artworkId,
      ...payload,
    });
  }

  emitArtworkComment(artworkId: string, payload: unknown) {
    this.server.to(this.artworkRoom(artworkId)).emit('artwork:comment', {
      artworkId,
      comment: payload,
    });
  }

  emitNotification(receiverId: string, payload: unknown) {
    this.server.to(this.userRoom(receiverId)).emit('notification:new', payload);
  }

  emitNotificationRead(receiverId: string, payload: { id: string }) {
    this.server.to(this.userRoom(receiverId)).emit('notification:read', payload);
  }

  emitNotificationReadAll(receiverId: string) {
    this.server.to(this.userRoom(receiverId)).emit('notification:readAll', {
      receiverId,
    });
  }

  emitChatMessage(conversationId: string, payload: unknown) {
    this.server.to(this.chatRoom(conversationId)).emit('chat:message:new', {
      conversationId,
      message: payload,
    });
  }

  emitChatRead(
    conversationId: string,
    payload: { conversationId: string; userId: string; readAt?: string | null },
  ) {
    this.server.to(this.chatRoom(conversationId)).emit('chat:read', payload);
  }

  private artworkRoom(artworkId: string) {
    return `artwork:${artworkId}`;
  }

  private userRoom(userId: string) {
    return `user:${userId}`;
  }

  private chatRoom(conversationId: string) {
    return `chat:${conversationId}`;
  }
}

