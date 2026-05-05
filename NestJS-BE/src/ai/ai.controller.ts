import { Body, Controller, Post, UseGuards } from '@nestjs/common';
import { AiService } from './ai.service';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { SuggestArtworkDescriptionDto } from './dto/suggest-artwork-description.dto';
import { SuggestChallengeDraftDto } from './dto/suggest-challenge-draft.dto';
import { SuggestDrawPaletteDto } from './dto/suggest-draw-palette.dto';

@Controller('ai')
export class AiController {
  constructor(private readonly aiService: AiService) {}

  @UseGuards(JwtAuthGuard)
  @Post('suggest-draw-palette')
  suggestDrawPalette(@Body() dto: SuggestDrawPaletteDto) {
    return this.aiService.suggestDrawPalette(dto);
  }

  @UseGuards(JwtAuthGuard)
  @Post('suggest-artwork-description')
  suggestArtworkDescription(@Body() dto: SuggestArtworkDescriptionDto) {
    return this.aiService.suggestArtworkDescription(dto);
  }

  @UseGuards(JwtAuthGuard)
  @Post('suggest-challenge-draft')
  suggestChallengeDraft(@Body() dto: SuggestChallengeDraftDto) {
    return this.aiService.suggestChallengeDraft(dto);
  }
}
