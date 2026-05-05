import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  ForbiddenException,
  Get,
  Param,
  Patch,
  Post,
  Put,
  Query,
  Req,
  UploadedFile,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import type { Request } from 'express';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { JwtPayload } from '../auth/types/jwt-payload.type';
import { UsersService } from './users.service';
import { UpdateProfileDto } from './dto/update-profile.dto';
import { FileInterceptor } from '@nestjs/platform-express';
import { diskStorage } from 'multer';
import { extname } from 'path';
import { ContentService } from '../content/content.service';

type AuthenticatedRequest = Request & { user: JwtPayload };

@UseGuards(JwtAuthGuard)
@Controller('users')
export class UsersController {
  constructor(
    private readonly usersService: UsersService,
    private readonly contentService: ContentService,
  ) {}

  @Get('profile')
  async getProfile(@Req() req: AuthenticatedRequest) {
    const user = await this.usersService.findById(req.user.sub);
    if (!user) return null;
    return {
      id: user.id,
      email: user.email,
      username: user.username,
      fullName: user.fullName,
      avatarUrl: user.avatarUrl,
      bio: user.bio,
      role: user.role,
      isActive: user.isActive,
      createdAt: user.createdAt,
      updatedAt: user.updatedAt,
    };
  }

  @Put('profile')
  async updateProfile(
    @Req() req: AuthenticatedRequest,
    @Body() dto: UpdateProfileDto,
  ) {
    const updated = await this.usersService.updateProfile(req.user.sub, {
      fullName: dto.fullName,
      bio: dto.bio ?? null,
      avatarUrl: dto.avatarUrl ?? null,
    });
    if (!updated) return null;
    return {
      id: updated.id,
      email: updated.email,
      username: updated.username,
      fullName: updated.fullName,
      avatarUrl: updated.avatarUrl,
      bio: updated.bio,
      role: updated.role,
      isActive: updated.isActive,
      createdAt: updated.createdAt,
      updatedAt: updated.updatedAt,
    };
  }

  @Post('avatar')
  @UseInterceptors(
    FileInterceptor('file', {
      storage: diskStorage({
        destination: './uploads/avatars',
        filename: (
          _req: Request,
          file: Express.Multer.File,
          cb: (error: Error | null, filename: string) => void,
        ) => {
          const unique = `${Date.now()}-${Math.round(Math.random() * 1e9)}`;
          cb(null, `avatar-${unique}${extname(file.originalname) || '.png'}`);
        },
      }),
    }),
  )
  async uploadAvatar(
    @Req() req: AuthenticatedRequest,
    @UploadedFile() file?: Express.Multer.File,
  ) {
    if (!file) throw new BadRequestException('Avatar file is required');
    const avatarUrl = `/uploads/avatars/${file.filename}`;
    const updated = await this.usersService.updateProfile(req.user.sub, { avatarUrl });
    return {
      avatarUrl,
      user: updated
        ? {
            id: updated.id,
            email: updated.email,
            username: updated.username,
            fullName: updated.fullName,
            avatarUrl: updated.avatarUrl,
            bio: updated.bio,
            role: updated.role,
            isActive: updated.isActive,
            createdAt: updated.createdAt,
            updatedAt: updated.updatedAt,
          }
        : null,
    };
  }

  @Get(':id/profile')
  async getPublicProfile(@Param('id') id: string) {
    const user = await this.usersService.findById(id);
    if (!user) return null;
    const artworks = await this.contentService.getMyArtworks(id);
    return {
      id: user.id,
      username: user.username,
      fullName: user.fullName,
      avatarUrl: user.avatarUrl,
      bio: user.bio,
      totalArtworks: artworks.length,
    };
  }

  @Get(':id/artworks')
  async getPublicArtworks(
    @Param('id') id: string,
    @Req() req: AuthenticatedRequest,
  ) {
    return this.contentService.getUserPublicArtworks(id, req.user.sub);
  }

  @Get('search')
  async searchUsers(@Query('search') search?: string) {
    if (!search || !search.trim()) return [];
    const users = await this.usersService.searchUsers(search);
    return users.map((u) => ({
      id: u.id,
      fullName: u.fullName,
      username: u.username,
      email: u.email,
      avatarUrl: u.avatarUrl,
      bio: u.bio,
    }));
  }

  @Delete('me')
  async deleteMe(@Req() req: AuthenticatedRequest) {
    await this.usersService.deleteUser(req.user.sub);
    return { deleted: true };
  }

  @Get('/admin/list')
  async adminListUsers(@Req() req: AuthenticatedRequest) {
    this.assertAdmin(req);
    const users = await this.usersService.listUsers();
    return users.map((u) => ({
      id: u.id,
      username: u.username,
      email: u.email,
      fullName: u.fullName,
      role: u.role,
      isActive: u.isActive,
      createdAt: u.createdAt,
    }));
  }

  @Patch('/admin/:id/active')
  async adminSetUserActive(
    @Req() req: AuthenticatedRequest,
    @Param('id') id: string,
    @Body() body: { isActive?: boolean },
  ) {
    this.assertAdmin(req);
    const isActive = body?.isActive === true;
    const user = await this.usersService.setActive(id, isActive);
    if (!user) throw new BadRequestException('User not found');
    return { id: user.id, isActive: user.isActive };
  }

  @Delete('/admin/:id')
  async adminDeleteUser(@Req() req: AuthenticatedRequest, @Param('id') id: string) {
    this.assertAdmin(req);
    await this.usersService.deleteUser(id);
    return { deleted: true };
  }

  private assertAdmin(req: AuthenticatedRequest) {
    if (req.user.role !== 'admin') {
      throw new ForbiddenException('Admin role required');
    }
  }
}
