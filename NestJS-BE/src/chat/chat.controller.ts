import {
  Body,
  Controller,
  Get,
  Param,
  ParseIntPipe,
  Patch,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import type { Request } from 'express';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { JwtPayload } from '../auth/types/jwt-payload.type';
import { ChatService } from './chat.service';
import { CreateDirectConversationDto } from './dto/create-direct-conversation.dto';
import { SendMessageDto } from './dto/send-message.dto';

type AuthenticatedRequest = Request & { user: JwtPayload };

@Controller('chat')
@UseGuards(JwtAuthGuard)
export class ChatController {
  constructor(private readonly chatService: ChatService) {}

  @Get('conversations')
  getConversations(@Req() req: AuthenticatedRequest) {
    return this.chatService.getConversations(req.user.sub);
  }

  @Post('conversations/direct')
  createDirectConversation(
    @Req() req: AuthenticatedRequest,
    @Body() dto: CreateDirectConversationDto,
  ) {
    return this.chatService.createOrGetDirectConversation(
      req.user.sub,
      dto.targetUserId,
      dto.targetUsername,
    );
  }

  @Get('conversations/:id')
  getConversationById(@Req() req: AuthenticatedRequest, @Param('id') id: string) {
    return this.chatService.getConversationById(id, req.user.sub);
  }

  @Get('conversations/:id/messages')
  getMessages(
    @Req() req: AuthenticatedRequest,
    @Param('id') id: string,
    @Query('before') before?: string,
    @Query('limit', new ParseIntPipe({ optional: true })) limit?: number,
  ) {
    return this.chatService.getMessages(id, req.user.sub, before, limit);
  }

  @Post('conversations/:id/messages')
  sendMessage(
    @Req() req: AuthenticatedRequest,
    @Param('id') id: string,
    @Body() dto: SendMessageDto,
  ) {
    return this.chatService.sendMessage(id, req.user.sub, dto.content);
  }

  @Patch('conversations/:id/read')
  markRead(@Req() req: AuthenticatedRequest, @Param('id') id: string) {
    return this.chatService.markConversationRead(id, req.user.sub);
  }

  @Get('conversations/:id/read-state')
  getReadState(@Req() req: AuthenticatedRequest, @Param('id') id: string) {
    return this.chatService.getReadState(id, req.user.sub);
  }
}
