import { IsNotEmpty, IsString, MaxLength } from 'class-validator';

export class PostCommentDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(2000)
  content!: string;
}
