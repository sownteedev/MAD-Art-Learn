import {
  Body,
  Controller,
  Get,
  NotFoundException,
  Param,
  Put,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ContentService } from './content.service';
import { OptionalJwtAuthGuard } from '../auth/optional-jwt-auth.guard';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import type { Request } from 'express';
import { JwtPayload } from '../auth/types/jwt-payload.type';
import { CreateTutorialDto } from './dto/create-tutorial.dto';
import { UpdateTutorialDto } from './dto/update-tutorial.dto';

type ReqWithOptionalUser = Request & { user?: JwtPayload };
type AuthenticatedRequest = Request & { user: JwtPayload };

@Controller()
export class ContentController {
  constructor(private readonly contentService: ContentService) {}

  @Get('tutorials')
  getTutorials(
    @Query('q') q?: string,
    @Query('search') search?: string,
    @Query('category') category?: string,
  ) {
    const text = (q ?? search)?.trim();
    return this.contentService.getTutorials(
      text && text.length > 0 ? text : undefined,
      category?.trim(),
    );
  }

  @UseGuards(OptionalJwtAuthGuard)
  @Get('tutorials/:id')
  async getTutorialById(
    @Param('id') id: string,
    @Req() req: ReqWithOptionalUser,
  ) {
    const userId = req.user?.sub ?? null;
    const tutorial = await this.contentService.getTutorialById(id, userId);
    if (!tutorial) {
      throw new NotFoundException('Tutorial not found');
    }
    return tutorial;
  }

  @Get('tutorials/:id/reviews')
  getTutorialReviews(@Param('id') id: string) {
    return this.contentService.getTutorialReviews(id);
  }

  @UseGuards(JwtAuthGuard)
  @Post('tutorials')
  createTutorial(
    @Req() req: AuthenticatedRequest,
    @Body() dto: CreateTutorialDto,
  ) {
    return this.contentService.createTutorial(req.user.sub, dto);
  }

  @UseGuards(JwtAuthGuard)
  @Put('tutorials/:id')
  updateTutorial(
    @Param('id') id: string,
    @Req() req: AuthenticatedRequest,
    @Body() dto: UpdateTutorialDto,
  ) {
    return this.contentService.updateTutorial(req.user.sub, id, dto);
  }

  @UseGuards(OptionalJwtAuthGuard)
  @Get('artworks/feed')
  getArtworksFeed(
    @Req() req: ReqWithOptionalUser,
    @Query('q') q?: string,
    @Query('search') search?: string,
  ) {
    const userId = req.user?.sub ?? null;
    const text = (q ?? search)?.trim();
    return this.contentService.getArtworksFeed(
      userId,
      text && text.length > 0 ? text : undefined,
    );
  }
}
