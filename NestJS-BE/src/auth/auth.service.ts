import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcrypt';
import { randomBytes } from 'crypto';
import { UsersService } from '../users/users.service';
import { RegisterDto } from './dto/register.dto';
import { LoginDto } from './dto/login.dto';
import { JwtPayload } from './types/jwt-payload.type';
import { TokenBlacklistService } from './token-blacklist.service';
import { ForgotPasswordDto } from './dto/forgot-password.dto';
import { ResetPasswordDto } from './dto/reset-password.dto';
import { ChangePasswordDto } from './dto/change-password.dto';
import { RefreshTokenDto } from './dto/refresh-token.dto';

@Injectable()
export class AuthService {
  private readonly failedLoginMap = new Map<
    string,
    { count: number; lockUntilMs: number }
  >();
  private readonly resetTokens = new Map<
    string,
    { userId: string; expiresAtMs: number }
  >();

  constructor(
    private readonly usersService: UsersService,
    private readonly jwtService: JwtService,
    private readonly tokenBlacklistService: TokenBlacklistService,
  ) {}

  async register(dto: RegisterDto) {
    const existed = await this.usersService.findByEmail(dto.email);
    if (existed) {
      throw new BadRequestException('Email already exists');
    }
    const existedUsername = await this.usersService.findByUsername(dto.username);
    if (existedUsername) {
      throw new BadRequestException('Username already exists');
    }

    const passwordHash = await bcrypt.hash(dto.password, 10);
    const user = await this.usersService.createUser({
      email: dto.email,
      username: dto.username,
      fullName: dto.fullName,
      passwordHash,
    });
    return this.buildAuthResponse(user, true);
  }

  async login(dto: LoginDto) {
    this.assertNotRateLimited(dto.identifier);
    const user = await this.usersService.findByEmailOrUsername(dto.identifier);
    if (!user) {
      this.recordLoginFailure(dto.identifier);
      throw new UnauthorizedException('Invalid credentials');
    }

    const isMatch = await bcrypt.compare(dto.password, user.passwordHash);
    if (!isMatch) {
      this.recordLoginFailure(dto.identifier);
      throw new UnauthorizedException('Invalid credentials');
    }
    this.clearLoginFailures(dto.identifier);
    return this.buildAuthResponse(user, true);
  }

  async refresh(dto: RefreshTokenDto) {
    let payload: JwtPayload & { type?: string };
    try {
      payload = this.jwtService.verify(dto.refreshToken);
    } catch {
      throw new UnauthorizedException('Invalid refresh token');
    }
    if (payload.type !== 'refresh') {
      throw new UnauthorizedException('Invalid refresh token');
    }
    const user = await this.usersService.findById(payload.sub);
    if (!user) throw new UnauthorizedException('User not found');
    return this.buildAuthResponse(user, false);
  }

  async logout(rawToken?: string) {
    if (rawToken && rawToken.length > 10) {
      const decoded = this.jwtService.decode(rawToken) as { exp?: number } | null;
      const expMs = decoded?.exp ? decoded.exp * 1000 : Date.now() + 3600_000;
      this.tokenBlacklistService.revokeToken(rawToken, expMs - Date.now());
    }
    return { message: 'Logged out successfully' };
  }

  async me(payload: JwtPayload) {
    const user = await this.usersService.findById(payload.sub);
    if (!user) {
      throw new UnauthorizedException('User not found');
    }
    return this.toSafeUser(user);
  }

  async changePassword(payload: JwtPayload, dto: ChangePasswordDto) {
    const user = await this.usersService.findById(payload.sub);
    if (!user) throw new UnauthorizedException('User not found');
    const valid = await bcrypt.compare(dto.currentPassword, user.passwordHash);
    if (!valid) throw new BadRequestException('Current password is incorrect');
    const nextHash = await bcrypt.hash(dto.newPassword, 10);
    await this.usersService.updatePasswordHash(user.id, nextHash);
    return { message: 'Password changed successfully' };
  }

  async forgotPassword(dto: ForgotPasswordDto) {
    const user = await this.usersService.findByEmail(dto.email);
    if (!user) {
      return { message: 'If this email exists, reset instructions were sent' };
    }
    const token = randomBytes(24).toString('hex');
    this.resetTokens.set(token, {
      userId: user.id,
      expiresAtMs: Date.now() + 15 * 60 * 1000,
    });
    return {
      message: 'Reset token generated',
      resetToken: token,
      expiresInSeconds: 900,
    };
  }

  async resetPassword(dto: ResetPasswordDto) {
    const data = this.resetTokens.get(dto.token);
    if (!data || data.expiresAtMs < Date.now()) {
      throw new BadRequestException('Reset token is invalid or expired');
    }
    const user = await this.usersService.findById(data.userId);
    if (!user) {
      throw new BadRequestException('Reset token is invalid');
    }
    const nextHash = await bcrypt.hash(dto.newPassword, 10);
    await this.usersService.updatePasswordHash(user.id, nextHash);
    this.resetTokens.delete(dto.token);
    return { message: 'Password reset successfully' };
  }

  private buildAuthResponse(
    user: {
      id: string;
      email: string;
      username: string;
      role: string;
      fullName: string;
      avatarUrl: string | null;
      bio: string | null;
      isActive: boolean;
      createdAt: Date;
      updatedAt: Date;
    },
    includeRefreshToken: boolean,
  ) {
    const payload: JwtPayload = {
      sub: user.id,
      email: user.email,
      username: user.username,
      role: user.role,
    };

    const accessToken = this.jwtService.sign(payload);
    const refreshToken = this.jwtService.sign(
      { ...payload, type: 'refresh' },
      { expiresIn: '30d' as never },
    );

    return {
      accessToken,
      ...(includeRefreshToken ? { refreshToken } : {}),
      tokenType: 'Bearer',
      user: this.toSafeUser(user),
    };
  }

  private assertNotRateLimited(email: string) {
    const key = email.toLowerCase().trim();
    const state = this.failedLoginMap.get(key);
    if (!state) return;
    if (state.lockUntilMs > Date.now()) {
      throw new ForbiddenException('Too many failed attempts. Please wait.');
    }
  }

  private recordLoginFailure(email: string) {
    const key = email.toLowerCase().trim();
    const current = this.failedLoginMap.get(key) ?? { count: 0, lockUntilMs: 0 };
    current.count += 1;
    if (current.count >= 5) {
      current.lockUntilMs = Date.now() + 10 * 60 * 1000;
      current.count = 0;
    }
    this.failedLoginMap.set(key, current);
  }

  private clearLoginFailures(email: string) {
    this.failedLoginMap.delete(email.toLowerCase().trim());
  }

  private toSafeUser(user: {
    id: string;
    email: string;
    username: string;
    fullName: string;
    avatarUrl: string | null;
    bio: string | null;
    role: string;
    isActive: boolean;
    createdAt: Date;
    updatedAt: Date;
  }) {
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
}
