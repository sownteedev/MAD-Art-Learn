import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  ForbiddenException,
  Get,
  NotFoundException,
  Param,
  Patch,
  Post,
  Req,
  UploadedFile,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { CommunityService } from './community.service';
import { ContentService } from '../content/content.service';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { OptionalJwtAuthGuard } from '../auth/optional-jwt-auth.guard';
import type { Request } from 'express';
import { JwtPayload } from '../auth/types/jwt-payload.type';
import { PostCommentDto } from './dto/post-comment.dto';
import { PostReviewDto } from './dto/post-review.dto';
import { CreateArtworkDto } from './dto/create-artwork.dto';
import { CreateChallengeDto } from './dto/create-challenge.dto';
import { SubmitChallengeDto } from './dto/submit-challenge.dto';
import { ScoreSubmissionDto } from './dto/score-submission.dto';
import { CreateCreativeProjectDto } from './dto/create-creative-project.dto';
import { UpdateCreativeProjectDto } from './dto/update-creative-project.dto';
import { AddProjectArtworkDto } from './dto/add-project-artwork.dto';
import { FileInterceptor } from '@nestjs/platform-express';
import { diskStorage } from 'multer';
import { extname } from 'path';

type AuthenticatedRequest = Request & { user: JwtPayload };
type ReqWithOptionalUser = Request & { user?: JwtPayload };

@Controller()
export class CommunityController {
  constructor(
    private readonly communityService: CommunityService,
    private readonly contentService: ContentService,
  ) {}

  @UseGuards(OptionalJwtAuthGuard)
  @Get('artworks/:id')
  async getArtworkById(
    @Param('id') id: string,
    @Req() req: ReqWithOptionalUser,
  ) {
    const userId = req.user?.sub ?? null;
    const artwork = await this.contentService.getArtworkById(id, userId);
    if (!artwork) {
      throw new NotFoundException('Artwork not found');
    }
    return artwork;
  }

  @UseGuards(JwtAuthGuard)
  @Post('artworks/:id/like')
  likeArtwork(
    @Param('id') artworkId: string,
    @Req() req: AuthenticatedRequest,
  ) {
    return this.communityService.likeArtwork(req.user.sub, artworkId);
  }

  @UseGuards(JwtAuthGuard)
  @Delete('artworks/:id/like')
  unlikeArtwork(
    @Param('id') artworkId: string,
    @Req() req: AuthenticatedRequest,
  ) {
    return this.communityService.unlikeArtwork(req.user.sub, artworkId);
  }

  @Get('artworks/:id/comments')
  getComments(@Param('id') artworkId: string) {
    return this.communityService.getComments(artworkId);
  }

  @UseGuards(JwtAuthGuard)
  @Post('artworks/:id/comments')
  postComment(
    @Param('id') artworkId: string,
    @Req() req: AuthenticatedRequest,
    @Body() dto: PostCommentDto,
  ) {
    return this.communityService.postComment(req.user.sub, artworkId, dto.content);
  }

  @UseGuards(JwtAuthGuard)
  @Delete('artworks/comments/:commentId')
  deleteComment(
    @Param('commentId') commentId: string,
    @Req() req: AuthenticatedRequest,
  ) {
    return this.communityService.deleteComment(req.user.sub, commentId);
  }

  @UseGuards(JwtAuthGuard)
  @Post('tutorials/:id/favorite')
  addFavorite(
    @Param('id') tutorialId: string,
    @Req() req: AuthenticatedRequest,
  ) {
    return this.communityService.addFavorite(req.user.sub, tutorialId);
  }

  @UseGuards(JwtAuthGuard)
  @Delete('tutorials/:id/favorite')
  removeFavorite(
    @Param('id') tutorialId: string,
    @Req() req: AuthenticatedRequest,
  ) {
    return this.communityService.removeFavorite(req.user.sub, tutorialId);
  }

  @UseGuards(JwtAuthGuard)
  @Post('tutorials/:id/reviews')
  postReview(
    @Param('id') tutorialId: string,
    @Req() req: AuthenticatedRequest,
    @Body() dto: PostReviewDto,
  ) {
    return this.communityService.upsertReview(
      req.user.sub,
      tutorialId,
      dto.rating,
      dto.comment,
    );
  }

  @UseGuards(JwtAuthGuard)
  @Post('artworks')
  createArtwork(
    @Req() req: AuthenticatedRequest,
    @Body() dto: CreateArtworkDto,
  ) {
    return this.communityService.createArtwork(req.user.sub, dto);
  }

  @UseGuards(JwtAuthGuard)
  @Post('artworks/upload')
  @UseInterceptors(
    FileInterceptor('file', {
      storage: diskStorage({
        destination: './uploads/artworks',
        filename: (
          _req: Request,
          file: Express.Multer.File,
          cb: (error: Error | null, filename: string) => void,
        ) => {
          const unique = `${Date.now()}-${Math.round(Math.random() * 1e9)}`;
          cb(null, `artwork-${unique}${extname(file.originalname) || '.png'}`);
        },
      }),
    }),
  )
  async uploadArtwork(@UploadedFile() file?: Express.Multer.File) {
    if (!file) throw new BadRequestException('Artwork file is required');
    return { imageUrl: `/uploads/artworks/${file.filename}` };
  }

  @UseGuards(JwtAuthGuard)
  @Delete('artworks/:id')
  deleteArtwork(
    @Param('id') artworkId: string,
    @Req() req: AuthenticatedRequest,
  ) {
    return this.communityService.deleteArtwork(req.user.sub, artworkId);
  }

  @UseGuards(JwtAuthGuard)
  @Get('me/artworks')
  getMyArtworks(@Req() req: AuthenticatedRequest) {
    return this.contentService.getMyArtworks(req.user.sub);
  }

  @UseGuards(JwtAuthGuard)
  @Get('me/liked-artworks')
  getLikedArtworks(@Req() req: AuthenticatedRequest) {
    return this.contentService.getLikedArtworks(req.user.sub);
  }

  @UseGuards(JwtAuthGuard)
  @Get('me/favorite-tutorials')
  getFavoriteTutorials(@Req() req: AuthenticatedRequest) {
    return this.contentService.getFavoriteTutorials(req.user.sub);
  }

  @UseGuards(JwtAuthGuard)
  @Get('creative-projects/me')
  listMyCreativeProjects(@Req() req: AuthenticatedRequest) {
    return this.communityService.listMyCreativeProjects(req.user.sub);
  }

  @UseGuards(JwtAuthGuard)
  @Post('creative-projects')
  createCreativeProject(
    @Req() req: AuthenticatedRequest,
    @Body() dto: CreateCreativeProjectDto,
  ) {
    return this.communityService.createCreativeProject(req.user.sub, dto);
  }

  @UseGuards(JwtAuthGuard)
  @Get('creative-projects/:id/available-artworks')
  listAvailableArtworksForProject(
    @Req() req: AuthenticatedRequest,
    @Param('id') projectId: string,
  ) {
    return this.communityService.listArtworksAvailableForProject(
      req.user.sub,
      projectId,
    );
  }

  @UseGuards(JwtAuthGuard)
  @Get('creative-projects/:id')
  async getCreativeProject(
    @Req() req: AuthenticatedRequest,
    @Param('id') projectId: string,
  ) {
    const detail = await this.communityService.getCreativeProjectDetail(
      req.user.sub,
      projectId,
    );
    if (!detail) throw new NotFoundException('Project not found');
    return detail;
  }

  @UseGuards(JwtAuthGuard)
  @Patch('creative-projects/:id')
  updateCreativeProject(
    @Req() req: AuthenticatedRequest,
    @Param('id') projectId: string,
    @Body() dto: UpdateCreativeProjectDto,
  ) {
    return this.communityService.updateCreativeProject(
      req.user.sub,
      projectId,
      dto,
    );
  }

  @UseGuards(JwtAuthGuard)
  @Delete('creative-projects/:id')
  deleteCreativeProject(
    @Req() req: AuthenticatedRequest,
    @Param('id') projectId: string,
  ) {
    return this.communityService.deleteCreativeProject(req.user.sub, projectId);
  }

  @UseGuards(JwtAuthGuard)
  @Post('creative-projects/:id/artworks')
  addArtworkToCreativeProject(
    @Req() req: AuthenticatedRequest,
    @Param('id') projectId: string,
    @Body() dto: AddProjectArtworkDto,
  ) {
    return this.communityService.addArtworkToCreativeProject(
      req.user.sub,
      projectId,
      dto.artworkId,
    );
  }

  @UseGuards(JwtAuthGuard)
  @Delete('creative-projects/:id/artworks/:artworkId')
  removeArtworkFromCreativeProject(
    @Req() req: AuthenticatedRequest,
    @Param('id') projectId: string,
    @Param('artworkId') artworkId: string,
  ) {
    return this.communityService.removeArtworkFromCreativeProject(
      req.user.sub,
      projectId,
      artworkId,
    );
  }

  @UseGuards(JwtAuthGuard)
  @Get('notifications')
  getNotifications(@Req() req: AuthenticatedRequest) {
    return this.communityService.getNotifications(req.user.sub);
  }

  @UseGuards(JwtAuthGuard)
  @Patch('notifications/:id/read')
  markRead(@Req() req: AuthenticatedRequest, @Param('id') id: string) {
    return this.communityService.markNotificationRead(req.user.sub, id);
  }

  @UseGuards(JwtAuthGuard)
  @Patch('notifications/read-all')
  markReadAll(@Req() req: AuthenticatedRequest) {
    return this.communityService.markAllNotificationsRead(req.user.sub);
  }

  @UseGuards(JwtAuthGuard)
  @Delete('admin/artworks/:id')
  adminDeleteArtwork(@Req() req: AuthenticatedRequest, @Param('id') artworkId: string) {
    this.assertAdmin(req);
    return this.communityService.adminDeleteArtwork(artworkId);
  }

  @UseGuards(OptionalJwtAuthGuard)
  @Get('challenges')
  listChallenges(@Req() req: ReqWithOptionalUser) {
    return this.communityService.listChallenges(req.user?.sub ?? null);
  }

  @UseGuards(OptionalJwtAuthGuard)
  @Get('challenges/:id')
  getChallengeById(@Param('id') challengeId: string, @Req() req: ReqWithOptionalUser) {
    return this.communityService.getChallengeById(challengeId, req.user?.sub ?? null);
  }

  @UseGuards(OptionalJwtAuthGuard)
  @Get('challenges/:id/submissions')
  getChallengeSubmissions(@Param('id') challengeId: string, @Req() req: ReqWithOptionalUser) {
    return this.communityService.getChallengeSubmissions(challengeId, req.user?.sub ?? null);
  }

  @UseGuards(JwtAuthGuard)
  @Post('challenges')
  createChallenge(@Req() req: AuthenticatedRequest, @Body() dto: CreateChallengeDto) {
    return this.communityService.createChallenge(req.user.sub, dto);
  }

  @UseGuards(JwtAuthGuard)
  @Post('challenges/:id/accept')
  acceptChallenge(@Req() req: AuthenticatedRequest, @Param('id') challengeId: string) {
    return this.communityService.acceptChallenge(req.user.sub, challengeId);
  }

  @UseGuards(JwtAuthGuard)
  @Post('challenges/:id/submissions')
  submitChallenge(
    @Req() req: AuthenticatedRequest,
    @Param('id') challengeId: string,
    @Body() dto: SubmitChallengeDto,
  ) {
    return this.communityService.submitChallenge(req.user.sub, challengeId, dto);
  }

  @UseGuards(JwtAuthGuard)
  @Patch('challenges/:id/submissions/:submissionId/score')
  scoreChallengeSubmission(
    @Req() req: AuthenticatedRequest,
    @Param('id') challengeId: string,
    @Param('submissionId') submissionId: string,
    @Body() dto: ScoreSubmissionDto,
  ) {
    return this.communityService.scoreChallengeSubmission(
      req.user.sub,
      challengeId,
      submissionId,
      dto,
    );
  }

  private assertAdmin(req: AuthenticatedRequest) {
    if (req.user.role !== 'admin') {
      throw new ForbiddenException('Admin role required');
    }
  }
}
