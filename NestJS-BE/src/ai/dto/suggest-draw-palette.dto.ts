import { IsIn, IsOptional, IsString, MinLength } from 'class-validator';

export class SuggestDrawPaletteDto {
  @IsString()
  @MinLength(32)
  imageBase64!: string;

  @IsOptional()
  @IsString()
  mimeType?: string;

  @IsOptional()
  @IsIn(['vi', 'en'])
  locale?: string;

  /** Current brush color as #RRGGBB (optional) */
  @IsOptional()
  @IsString()
  accentHex?: string;
}
