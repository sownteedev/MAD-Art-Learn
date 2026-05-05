import { IsOptional, IsString, IsUUID, Matches, ValidateIf } from 'class-validator';

export class CreateDirectConversationDto {
  @IsOptional()
  @ValidateIf((o: CreateDirectConversationDto) => !o.targetUsername)
  @IsUUID()
  targetUserId?: string;

  @IsOptional()
  @ValidateIf((o: CreateDirectConversationDto) => !o.targetUserId)
  @IsString()
  @Matches(/^[a-zA-Z0-9_]{3,30}$/)
  targetUsername?: string;
}
