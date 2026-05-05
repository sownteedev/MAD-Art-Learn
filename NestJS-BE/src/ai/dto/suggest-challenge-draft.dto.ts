import { IsIn, IsOptional, IsString, MinLength } from 'class-validator';

export class SuggestChallengeDraftDto {
  @IsString()
  @MinLength(2, { message: 'idea must be at least 2 characters' })
  idea!: string;

  @IsOptional()
  @IsIn(['vi', 'en'])
  locale?: string;
}
