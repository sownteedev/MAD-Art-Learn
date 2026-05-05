import { Injectable } from '@nestjs/common';

@Injectable()
export class TokenBlacklistService {
  private readonly tokens = new Map<string, number>();

  revokeToken(token: string, expiresInMs: number) {
    this.tokens.set(token, Date.now() + Math.max(expiresInMs, 0));
  }

  isRevoked(token: string): boolean {
    this.cleanup();
    return this.tokens.has(token);
  }

  private cleanup() {
    const now = Date.now();
    for (const [token, exp] of this.tokens.entries()) {
      if (exp <= now) this.tokens.delete(token);
    }
  }
}
