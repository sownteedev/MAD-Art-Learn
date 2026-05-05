import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { UserEntity } from './entities/user.entity';

@Injectable()
export class UsersService {
  constructor(
    @InjectRepository(UserEntity)
    private readonly usersRepository: Repository<UserEntity>,
  ) {}

  async findByEmail(email: string): Promise<UserEntity | null> {
    return this.usersRepository.findOne({
      where: { email: email.toLowerCase().trim() },
    });
  }

  async findByUsername(username: string): Promise<UserEntity | null> {
    return this.usersRepository.findOne({
      where: { username: username.toLowerCase().trim() },
    });
  }

  async findByEmailOrUsername(identifier: string): Promise<UserEntity | null> {
    const v = identifier.toLowerCase().trim();
    return this.usersRepository
      .createQueryBuilder('u')
      .where('LOWER(u.email) = :v OR LOWER(u.username) = :v', { v })
      .getOne();
  }

  async findById(id: string): Promise<UserEntity | null> {
    return this.usersRepository.findOne({ where: { id } });
  }

  async createUser(params: {
    email: string;
    username: string;
    fullName: string;
    passwordHash: string;
  }): Promise<UserEntity> {
    const user = this.usersRepository.create({
      email: params.email.toLowerCase().trim(),
      username: params.username.toLowerCase().trim(),
      fullName: params.fullName.trim(),
      passwordHash: params.passwordHash,
      role: 'user',
      isActive: true,
      avatarUrl: null,
      bio: null,
    });
    return this.usersRepository.save(user);
  }

  async updateProfile(
    userId: string,
    params: {
      fullName?: string;
      bio?: string | null;
      avatarUrl?: string | null;
    },
  ): Promise<UserEntity | null> {
    const user = await this.findById(userId);
    if (!user) return null;
    if (params.fullName != null) user.fullName = params.fullName.trim();
    if (params.bio !== undefined) user.bio = params.bio;
    if (params.avatarUrl !== undefined) user.avatarUrl = params.avatarUrl;
    return this.usersRepository.save(user);
  }

  async updatePasswordHash(userId: string, passwordHash: string): Promise<void> {
    await this.usersRepository.update({ id: userId }, { passwordHash });
  }

  async searchUsers(keyword: string): Promise<UserEntity[]> {
    const q = keyword.trim().toLowerCase();
    if (!q) return [];
    return this.usersRepository
      .createQueryBuilder('u')
      .where(
        'LOWER(u.full_name) LIKE :q OR LOWER(u.email) LIKE :q OR LOWER(u.username) LIKE :q',
        {
        q: `%${q}%`,
        },
      )
      .orderBy('u.created_at', 'DESC')
      .limit(20)
      .getMany();
  }

  async listUsers(): Promise<UserEntity[]> {
    return this.usersRepository.find({
      order: { createdAt: 'DESC' },
    });
  }

  async setActive(userId: string, isActive: boolean): Promise<UserEntity | null> {
    const user = await this.findById(userId);
    if (!user) return null;
    user.isActive = isActive;
    return this.usersRepository.save(user);
  }

  async deleteUser(userId: string): Promise<void> {
    await this.usersRepository.delete({ id: userId });
  }
}
