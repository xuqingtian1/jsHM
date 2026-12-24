import { ChatMessage, LlmClient } from './LlmClient';
import { IntentResult, SuggestedItem } from '../model/DataTypes';
import { AppState } from '../model/ChecklistStore';
import { localParseIntent } from '../model/Templates';

interface IntentJson {
  destination?: string;
  timeText?: string;
  purpose?: string;
  weatherRain?: boolean;
  weatherMentioned?: boolean;
  addItems?: SuggestedItem[];
}

const SYSTEM_PROMPT: string =
  '你是出门清单的意图识别器。只输出一个JSON对象，不要解释，不要代码块。' +
  '字段：destination(地点，无则空串)、timeText(时间段，无则空串)、purpose(目的，无则空串)、' +
  'weatherRain(布尔：是否下雨或需要带伞)、weatherMentioned(布尔：用户是否明确提到天气，如“下雨”“不下雨”“晴天”)、' +
  'addItems(根据用户目的建议要带的物品数组，0到2项，每项{"name":"物品名","reason":"10字内的理由"}；只给当前清单里没有的物品，不要重复；没有明确目的就给空数组)。' +
  '每个文字字段不超过10个字。物品只用常见、具体的东西。只依据用户原话和给定上下文判断，不要编造地点。';

const NO_RAIN_WORDS: string[] = ['不下雨', '没雨', '雨停', '不用伞', '不用带伞', '晴天', '天晴'];

export class IntentParser {
  static async parse(query: string, state: AppState): Promise<IntentResult> {
    if (!LlmClient.hasKey()) {
      return localParseIntent(query);
    }
    const names: string[] = [];
    for (const item of state.items) {
      names.push(item.name);
    }
    const context: string = '当前位置：' + state.locationText + '；今日安排：' + state.scheduleText +
      '；已知下雨：' + (state.rain ? '是' : '否') + '；当前清单：' + names.join('、') + '。';
    const messages: ChatMessage[] = [
      { role: 'system', content: SYSTEM_PROMPT },
      { role: 'user', content: context + '用户说：' + query }
    ];
    const raw: string | null = await LlmClient.ask(messages);
    if (raw === null) {
      return localParseIntent(query);
    }
    const result: IntentResult | null = IntentParser.extract(raw);
    if (result !== null) {
      IntentParser.applyWeatherGuard(query, result);
      return result;
    }
    return localParseIntent(query);
  }

  static extract(raw: string): IntentResult | null {
    const start: number = raw.indexOf('{');
    const end: number = raw.lastIndexOf('}');
    if (start < 0 || end <= start) {
      return null;
    }
    try {
      const parsed: IntentJson = JSON.parse(raw.slice(start, end + 1)) as IntentJson;
      const destination: string = typeof parsed.destination === 'string' ? parsed.destination.trim() : '';
      const timeText: string = typeof parsed.timeText === 'string' ? parsed.timeText.trim() : '';
      const purpose: string = typeof parsed.purpose === 'string' ? parsed.purpose.trim() : '';
      const weatherRain: boolean = parsed.weatherRain === true;
      return {
        destination: destination.slice(0, 10),
        timeText: timeText.slice(0, 10),
        purpose: purpose.slice(0, 10),
        weatherRain: weatherRain,
        weatherMentioned: parsed.weatherMentioned === true,
        suggestions: IntentParser.extractSuggestions(parsed.addItems),
        source: 'llm'
      };
    } catch (error) {
      return null;
    }
  }

  static applyWeatherGuard(query: string, intent: IntentResult): void {
    let noRain: boolean = false;
    for (const word of NO_RAIN_WORDS) {
      if (query.includes(word)) {
        noRain = true;
        break;
      }
    }
    if (noRain) {
      intent.weatherRain = false;
      intent.weatherMentioned = true;
    } else if (query.includes('雨') || query.includes('伞')) {
      intent.weatherRain = true;
      intent.weatherMentioned = true;
    }
  }

  static extractSuggestions(raw: SuggestedItem[] | undefined): SuggestedItem[] {
    const list: SuggestedItem[] = [];
    if (raw === undefined) {
      return list;
    }
    for (let i = 0; i < raw.length && list.length < 2; i++) {
      const cand: SuggestedItem = raw[i];
      if (cand === undefined || cand === null || typeof cand.name !== 'string') {
        continue;
      }
      const name: string = cand.name.trim().slice(0, 6);
      if (name.length === 0) {
        continue;
      }
      let duplicated: boolean = false;
      for (const kept of list) {
        if (kept.name === name) {
          duplicated = true;
          break;
        }
      }
      if (duplicated) {
        continue;
      }
      const text: string = typeof cand.reason === 'string' ? cand.reason.trim().slice(0, 12) : '';
      const clean: SuggestedItem = { name: name, reason: text.length > 0 ? text : '你提到要用' };
      list.push(clean);
    }
    return list;
  }
}
