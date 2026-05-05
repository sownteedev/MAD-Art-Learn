import { IsUUID } from 'class-validator';

export class AddProjectArtworkDto {
  @IsUUID()
  artworkId!: string;
}
