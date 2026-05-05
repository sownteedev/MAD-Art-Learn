import { IsOptional, IsString, MaxLength, MinLength } from 'class-validator';

export class CreateCreativeProjectDto {
  @IsString()
  @MinLength(1)
  @MaxLength(255)
  title!: string;

  @IsOptional()
  @IsString()
  description?: string;
}
