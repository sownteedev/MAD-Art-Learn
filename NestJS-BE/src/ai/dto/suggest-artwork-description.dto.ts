import { IsIn, IsOptional, IsString } from 'class-validator';

export class SuggestArtworkDescriptionDto {
  @IsOptional()
  @IsString()
  title?: string;

  /** Raw base64 without data: URL prefix */
  @IsOptional()
  @IsString()
  imageBase64?: string;

  @IsOptional()
  @IsString()
  mimeType?: string;

  @IsOptional()
  @IsIn(['vi', 'en'])
  locale?: string;
}
