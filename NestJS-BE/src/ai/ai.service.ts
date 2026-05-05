import {
  BadRequestException,
  Injectable,
  Logger,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { SuggestArtworkDescriptionDto } from './dto/suggest-artwork-description.dto';
import { SuggestChallengeDraftDto } from './dto/suggest-challenge-draft.dto';
import { SuggestDrawPaletteDto } from './dto/suggest-draw-palette.dto';

type GeminiPart =
  | { text: string }
  | { inline_data: { mime_type: string; data: string } };

@Injectable()
export class AiService {
  private readonly logger = new Logger(AiService.name);

  constructor(private readonly configService: ConfigService) {}

  async suggestArtworkDescription(
    dto: SuggestArtworkDescriptionDto,
  ): Promise<{ title: string; description: string }> {
    const titleHint = dto.title?.trim() ?? '';
    const b64 = dto.imageBase64?.trim() ?? '';
    if (!titleHint && !b64) {
      throw new BadRequestException(
        'Provide at least a title or an image (imageBase64)',
      );
    }
    const locale = dto.locale === 'en' ? 'en' : 'vi';
    const mime = (dto.mimeType?.trim() || 'image/png').toLowerCase();

    const jsonRules =
      locale === 'en'
        ? `Return ONLY one JSON object (no markdown fences, no commentary, no "Here is", no labels before/after). Shape exactly:
{"title":"string","description":"string"}

Rules:
- title: short, catchy (max ~60 characters), suitable as the post title.
- description: 2–4 sentences, plain text only for the post body (no markdown, no **, no bullet labels like "Suggested title:").
- If a title hint is provided and still fits the image, you may keep or improve it; if empty, invent a title from the image.
- All user-facing text in English.`
        : `Chỉ trả về MỘT object JSON (không markdown, không giải thích, không câu kiểu "Tuyệt vời!", không tiêu đề như "**Tiêu đề gợi ý:**"). Đúng dạng:
{"title":"string","description":"string"}

Quy tắc:
- title: ngắn gọn, hấp dẫn (tối đa ~60 ký tự), dùng làm tiêu đề bài đăng.
- description: 2–4 câu, văn xuôi thuần cho phần mô tả (không markdown, không **, không ghi "Mô tả:" hay "Tiêu đề gợi ý").
- Nếu có gợi ý tiêu đề từ người dùng và hợp ảnh thì giữ hoặc chỉnh nhẹ; nếu rỗng thì đặt tiêu đề phù hợp ảnh.
- Toàn bộ nội dung hiển thị bằng tiếng Việt.`;

    const parts: GeminiPart[] = [];
    if (b64) {
      parts.push({
        text:
          locale === 'en'
            ? `You help a creative art app. Analyze the image.\n\n${jsonRules}\n\nOptional title hint from user (may be empty): "${titleHint}".`
            : `Bạn hỗ trợ app nghệ thuật. Phân tích ảnh tác phẩm.\n\n${jsonRules}\n\nGợi ý tiêu đề từ người dùng (có thể rỗng): "${titleHint}".`,
      });
      parts.push({ inline_data: { mime_type: mime, data: b64 } });
    } else {
      parts.push({
        text:
          locale === 'en'
            ? `The user will post artwork titled: "${titleHint}".\n\n${jsonRules}`
            : `Người dùng đăng tác phẩm với tiêu đề: "${titleHint}".\n\n${jsonRules}`,
      });
    }

    const raw = await this.callGemini(parts, {
      responseMimeType: 'application/json',
    });
    let parsed: Record<string, unknown>;
    try {
      parsed = this.parseJsonObject(raw);
    } catch {
      try {
        parsed = this.parseJsonObject(this.extractJsonObject(raw));
      } catch {
        throw new BadRequestException('Could not parse artwork AI JSON');
      }
    }
    const outTitle = String(parsed.title ?? '').trim();
    const outDesc = String(parsed.description ?? '').trim();
    if (!outDesc) {
      throw new BadRequestException('Could not generate description');
    }
    const finalTitle =
      outTitle ||
      (titleHint ? titleHint : this.shortTitleFromDescription(outDesc));
    return { title: finalTitle, description: outDesc };
  }

  async suggestDrawPalette(
    dto: SuggestDrawPaletteDto,
  ): Promise<{ colors: string[] }> {
    const b64 = dto.imageBase64.trim();
    const locale = dto.locale === 'en' ? 'en' : 'vi';
    const mime = (dto.mimeType?.trim() || 'image/png').toLowerCase();
    const accent = (dto.accentHex?.trim() ?? '').toUpperCase();

    const textVi = `Đây là ảnh chụp canvas vẽ tay (PNG), có thể chỉ vài nét hoặc nền trắng.

Trả về DUY NHẤT một JSON object (không markdown, không giải thích):
{"colors":["#RRGGBB","#RRGGBB","#RRGGBB","#RRGGBB","#RRGGBB","#RRGGBB"]}

Quy tắc:
- Đúng 6 màu, mỗi phần tử là chuỗi hex 7 ký tự dạng # + 6 ký tự hex (ví dụ #1A2B3C).
- Bảng màu hài hòa với nét vẽ hiện có, phù hợp tiếp tục tô digital (có sáng/tối, không toàn một sắc độ trừ khi tranh đơn sắc).
- Màu cọ hiện tại của người dùng (ưu tiên hài hòa, có thể làm accent): ${accent || '(không gửi)'}.
- Chỉ JSON, không thêm trường khác.`;

    const textEn = `This is a screenshot of a hand-drawn digital canvas (PNG); it may be sparse strokes or mostly white.

Return ONLY one JSON object (no markdown, no commentary):
{"colors":["#RRGGBB","#RRGGBB","#RRGGBB","#RRGGBB","#RRGGBB","#RRGGBB"]}

Rules:
- Exactly 6 colors; each string is # plus 6 hex digits (e.g. #1A2B3C).
- Palette should harmonize with existing strokes for continuing to paint digitally (include light/dark variety unless the piece is intentionally monochrome).
- User's current brush color (harmonize, may use as accent): ${accent || '(not provided)'}.
- JSON only; no extra fields.`;

    const parts: GeminiPart[] = [
      { text: locale === 'en' ? textEn : textVi },
      { inline_data: { mime_type: mime, data: b64 } },
    ];

    const raw = await this.callGemini(parts, {
      responseMimeType: 'application/json',
    });
    let parsed: Record<string, unknown>;
    try {
      parsed = this.parseJsonObject(raw);
    } catch {
      try {
        parsed = this.parseJsonObject(this.extractJsonObject(raw));
      } catch {
        throw new BadRequestException('Could not parse palette JSON');
      }
    }
    const colors = this.normalizeHexColorList(parsed.colors);
    if (colors.length < 4) {
      throw new BadRequestException('Could not generate enough palette colors');
    }
    return { colors };
  }

  async suggestChallengeDraft(
    dto: SuggestChallengeDraftDto,
  ): Promise<{ title: string; description: string; criteria: string }> {
    const locale = dto.locale === 'en' ? 'en' : 'vi';
    const idea = dto.idea.trim();

    const prompt =
      locale === 'en'
        ? `You help design an "art challenge" for a creative community app.

User idea (may be short or messy):
"""
${idea}
"""

Return ONLY valid JSON (no markdown fences) with this exact shape:
{"title":"string","description":"string","criteria":"string"}

Rules:
- title: catchy, concise (max ~80 chars)
- description: 2–4 sentences explaining the challenge
- criteria: bullet-style text (use \\n between bullets) for how submissions will be judged
- All text in English.`
        : `Bạn giúp thiết kế "thử thách nghệ thuật" cho ứng dụng cộng đồng sáng tạo.

Ý tưởng của người dùng (có thể ngắn hoặc chưa rõ):
"""
${idea}
"""

Chỉ trả về JSON hợp lệ (không dùng markdown) đúng cấu trúc:
{"title":"string","description":"string","criteria":"string"}

Quy tắc:
- title: ngắn gọn, hấp dẫn (tối đa ~80 ký tự)
- description: 2–4 câu giải thích thử thách
- criteria: gạch đầu dòng (dùng \\n giữa các dòng) mô tả tiêu chí chấm điểm
- Toàn bộ nội dung bằng tiếng Việt.`;

    const raw = await this.callGemini([{ text: prompt }]);
    const parsed = this.parseJsonObject(raw);
    const title = String(parsed.title ?? '').trim();
    const description = String(parsed.description ?? '').trim();
    const criteria = String(parsed.criteria ?? '').trim();
    if (!title || !description) {
      throw new BadRequestException('Could not generate challenge draft');
    }
    return { title, description, criteria: criteria || description };
  }

  private async callGemini(
    parts: GeminiPart[],
    gen?: { responseMimeType?: string },
  ): Promise<string> {
    const apiKey = this.configService.get<string>('GEMINI_API_KEY');
    if (!apiKey || !apiKey.trim()) {
      throw new ServiceUnavailableException(
        'AI is not configured (missing GEMINI_API_KEY)',
      );
    }
    // Default must match a model your API key can call (use ListModels if 404).
    const model =
      this.configService.get<string>('GEMINI_MODEL')?.trim() ||
      'gemini-2.5-flash';
    const url = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${encodeURIComponent(apiKey)}`;

    const generationConfig: Record<string, unknown> = {
      temperature: gen?.responseMimeType === 'application/json' ? 0.55 : 0.75,
      maxOutputTokens: 2048,
    };
    if (gen?.responseMimeType) {
      generationConfig.responseMimeType = gen.responseMimeType;
    }

    const res = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        contents: [{ role: 'user', parts }],
        generationConfig,
      }),
    });

    const text = await res.text();
    if (!res.ok) {
      this.logger.warn(`Gemini HTTP ${res.status}: ${text.slice(0, 500)}`);
      throw new BadRequestException('AI request failed');
    }
    let data: unknown;
    try {
      data = JSON.parse(text) as Record<string, unknown>;
    } catch {
      throw new BadRequestException('Invalid AI response');
    }
    const d = data as {
      candidates?: Array<{
        content?: { parts?: Array<{ text?: string }> };
      }>;
      error?: { message?: string };
    };
    const rawOut = d.candidates?.[0]?.content?.parts?.[0]?.text;
    if (typeof rawOut !== 'string' || !rawOut.trim()) {
      this.logger.warn(`Gemini empty: ${JSON.stringify(data).slice(0, 400)}`);
      throw new BadRequestException('Empty AI response');
    }
    return rawOut.trim();
  }

  /** Fallback when model returns prose around JSON */
  private extractJsonObject(raw: string): string {
    const t = raw.trim();
    const start = t.indexOf('{');
    const end = t.lastIndexOf('}');
    if (start >= 0 && end > start) {
      return t.slice(start, end + 1);
    }
    return t;
  }

  private normalizeHexColorList(raw: unknown): string[] {
    if (!Array.isArray(raw)) return [];
    const out: string[] = [];
    for (const item of raw) {
      let s = String(item ?? '').trim();
      if (!s.startsWith('#')) s = `#${s}`;
      if (/^#[0-9A-Fa-f]{6}$/i.test(s)) {
        out.push(s.toUpperCase());
      } else if (/^#[0-9A-Fa-f]{3}$/i.test(s)) {
        const x = s.slice(1).toLowerCase();
        out.push(`#${x[0]}${x[0]}${x[1]}${x[1]}${x[2]}${x[2]}`.toUpperCase());
      }
      if (out.length >= 8) break;
    }
    return out;
  }

  private shortTitleFromDescription(desc: string): string {
    const first = desc.split(/[.!?\n]/)[0]?.trim() ?? desc;
    const max = 56;
    if (first.length <= max) return first;
    return `${first.slice(0, max - 1).trim()}…`;
  }

  private parseJsonObject(raw: string): Record<string, unknown> {
    let t = raw.trim();
    const fence = /^```(?:json)?\s*([\s\S]*?)```$/m;
    const m = t.match(fence);
    if (m) t = m[1].trim();
    try {
      const obj = JSON.parse(t) as unknown;
      if (obj && typeof obj === 'object' && !Array.isArray(obj)) {
        return obj as Record<string, unknown>;
      }
    } catch (e) {
      this.logger.warn(`JSON parse failed: ${(e as Error).message}`);
    }
    throw new BadRequestException('Could not parse AI JSON');
  }
}
