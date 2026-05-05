import { IsNotEmpty, IsOptional, IsString, IsUUID } from 'class-validator';

export class SubmitChallengeDto {
  @IsUUID()
  artworkId!: string;

  @IsOptional()
  @IsString()
  @IsNotEmpty()
  note?: string;
}
