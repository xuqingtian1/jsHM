import { ChatMessage, LlmClient } from './LlmClient';
import { IntentResult } from '../model/DataTypes';
import { AppState } from '../model/ChecklistStore';
import { localParseIntent } from '../model/Templates';

interface IntentJson {
  destination?: string;
  timeText?: string;
  purpose?: string;
  weatherRain?: boolean;
}

const SYSTEM_PROMPT: string =
  '你是出门清单的意图识别器。只输出一个JSON对象，不要解释，不要代码块。' +
  '字段：destination(地点，无则空串)、timeText(时间段，无则空串)、purpose(目的，无则空串)、weatherRain(是否下雨，布尔)。' +
  '每个文字字段不超过10个字。只依据用户原话和给定上下文判断，不要编造地点。';

export class IntentParser {
  static async parse(query: string, state: AppState): Promise<IntentResult> {
    if (!LlmClient.hasKey()) {
      return localParseIntent(query);
    }
    const context: string = '当前位置：' + state.locationText + '；今日安排：' + state.scheduleText +
      '；已知下雨：' + (state.rain ? '是' : '否') + '。';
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
        source: 'llm'
      };
    } catch (error) {
      return null;
    }
  }
}
