import { ChecklistItem, IntentResult, SceneTemplate, SuggestedItem, TemplateSpec } from './DataTypes';

export const DORM_LAT: number = 34.2460;
export const DORM_LON: number = 108.9420;
export const DORM_RADIUS_M: number = 120;

export function defaultItems(): ChecklistItem[] {
  const list: ChecklistItem[] = [];
  list.push(new ChecklistItem('key', '钥匙', '出门就锁门', 'must'));
  list.push(new ChecklistItem('card', '学生卡', '教学楼要刷', 'must'));
  list.push(new ChecklistItem('umb', '伞', '今天有雨', 'must'));
  list.push(new ChecklistItem('log', '实验记录本', '只在有实验课时带', 'maybe'));
  return list;
}

export function placeTemplates(): SceneTemplate[] {
  const result: SceneTemplate[] = [];

  const lab: SceneTemplate = {
    place: '实验楼',
    note: '去时补工牌、实验记录本',
    items: [],
    dropIds: []
  };
  const labBadge: TemplateSpec = { id: 'badge', name: '工牌', reason: '实验楼要刷', group: 'must' };
  const labLog: TemplateSpec = { id: 'log', name: '实验记录本', reason: '实验课要用', group: 'must' };
  lab.items.push(labBadge);
  lab.items.push(labLog);
  result.push(lab);

  const teach: SceneTemplate = {
    place: '教学楼',
    note: '去时补课本，去掉工牌',
    items: [],
    dropIds: ['badge']
  };
  const teachBook: TemplateSpec = { id: 'book', name: '课本', reason: '第一节课要用', group: 'must' };
  teach.items.push(teachBook);
  result.push(teach);

  const canteen: SceneTemplate = {
    place: '食堂',
    note: '把学生卡改成食堂理由',
    items: [],
    dropIds: []
  };
  const canteenCard: TemplateSpec = { id: 'card', name: '学生卡', reason: '食堂要刷', group: 'must' };
  canteen.items.push(canteenCard);
  result.push(canteen);

  return result;
}

interface ExtraRule {
  key: string;
  name: string;
  reason: string;
}

const EXTRA_RULES: ExtraRule[] = [
  { key: '电脑', name: '笔记本电脑', reason: '你提到要带电脑' },
  { key: '充电器', name: '充电器', reason: '给设备充电' },
  { key: '作业', name: '作业本', reason: '要交作业' },
  { key: '水杯', name: '水杯', reason: '带上喝水' },
  { key: '跑步', name: '运动鞋', reason: '要去跑步' },
  { key: '快递', name: '手机', reason: '拿快递要扫码' },
  { key: '借书', name: '借书证', reason: '图书馆借书要刷' }
];

const NO_RAIN_WORDS: string[] = ['不下雨', '没雨', '雨停', '不用伞', '不用带伞', '晴天', '天晴'];

export function localParseIntent(query: string): IntentResult {
  let destination: string = '';
  let timeText: string = '';
  let purpose: string = '';
  let weatherRain: boolean = false;
  let weatherMentioned: boolean = false;

  if (query.includes('实验楼') || query.includes('实验')) {
    destination = '实验楼';
    purpose = '做实验';
  } else if (query.includes('教学楼') || query.includes('上课') || query.includes('早八') || query.includes('教室')) {
    destination = '教学楼';
    purpose = '上课';
  } else if (query.includes('食堂') || query.includes('吃饭')) {
    destination = '食堂';
    purpose = '吃饭';
  } else if (query.includes('图书馆') || query.includes('自习')) {
    destination = '图书馆';
    purpose = '自习';
  }

  if (query.includes('下午')) {
    timeText = '下午';
  } else if (query.includes('上午') || query.includes('早八') || query.includes('早上')) {
    timeText = '上午';
  } else if (query.includes('晚上')) {
    timeText = '晚上';
  }

  let noRainHit: boolean = false;
  for (const word of NO_RAIN_WORDS) {
    if (query.includes(word)) {
      noRainHit = true;
      break;
    }
  }
  if (noRainHit) {
    weatherMentioned = true;
    weatherRain = false;
  } else if (query.includes('雨') || query.includes('伞')) {
    weatherMentioned = true;
    weatherRain = true;
  }

  const suggestions: SuggestedItem[] = [];
  if (query.includes('英语') || query.includes('单词') || query.includes('听力')) {
    const book: SuggestedItem = { name: '英语书', reason: '要学英语' };
    suggestions.push(book);
    if (purpose.length === 0) {
      purpose = '学英语';
    }
  }
  for (const rule of EXTRA_RULES) {
    if (suggestions.length >= 2) {
      break;
    }
    if (query.includes(rule.key)) {
      const extra: SuggestedItem = { name: rule.name, reason: rule.reason };
      suggestions.push(extra);
    }
  }

  return {
    destination: destination,
    timeText: timeText,
    purpose: purpose,
    weatherRain: weatherRain,
    weatherMentioned: weatherMentioned,
    suggestions: suggestions,
    source: 'local'
  };
}
