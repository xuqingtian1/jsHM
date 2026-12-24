import { ChecklistItem, IntentResult, SceneTemplate } from './DataTypes';

export const DORM_LAT: number = 34.2460;
export const DORM_LON: number = 108.9420;
export const DORM_RADIUS_M: number = 120;

export function defaultItems(): ChecklistItem[] {
  return [
    new ChecklistItem('key', '钥匙', '出门就锁门', 'must'),
    new ChecklistItem('card', '学生卡', '教学楼要刷', 'must'),
    new ChecklistItem('umb', '伞', '今天有雨', 'must'),
    new ChecklistItem('log', '实验记录本', '只在有实验课时带', 'maybe')
  ];
}

export function placeTemplates(): SceneTemplate[] {
  return [
    {
      place: '实验楼',
      items: [
        { id: 'badge', name: '工牌', reason: '实验楼要刷', group: 'must' },
        { id: 'log', name: '实验记录本', reason: '实验课要用', group: 'must' }
      ],
      dropIds: []
    },
    {
      place: '教学楼',
      items: [
        { id: 'book', name: '课本', reason: '第一节课要用', group: 'must' }
      ],
      dropIds: ['badge']
    },
    {
      place: '食堂',
      items: [
        { id: 'card', name: '学生卡', reason: '食堂要刷', group: 'must' }
      ],
      dropIds: []
    }
  ];
}

export function localParseIntent(query: string): IntentResult {
  let destination: string = '';
  let timeText: string = '';
  let purpose: string = '';
  let weatherRain: boolean = false;

  if (query.includes('实验楼') || query.includes('实验')) {
    destination = '实验楼';
    purpose = '做实验';
  } else if (query.includes('教学楼') || query.includes('上课') || query.includes('早八')) {
    destination = '教学楼';
    purpose = '上课';
  } else if (query.includes('食堂') || query.includes('吃饭')) {
    destination = '食堂';
    purpose = '吃饭';
  }

  if (query.includes('下午')) {
    timeText = '下午';
  } else if (query.includes('上午') || query.includes('早八') || query.includes('早上')) {
    timeText = '上午';
  } else if (query.includes('晚上')) {
    timeText = '晚上';
  }

  if (query.includes('雨') || query.includes('伞')) {
    weatherRain = true;
  }

  return {
    destination: destination,
    timeText: timeText,
    purpose: purpose,
    weatherRain: weatherRain,
    source: 'local'
  };
}
