import { ToolEvidence } from '../model/DataTypes';
import { AppState } from '../model/ChecklistStore';
import { DORM_LAT, DORM_LON, DORM_RADIUS_M, placeTemplates } from '../model/Templates';
import { Coord, LocationService } from '../system/LocationService';

export class ToolKit {
  static querySchedule(state: AppState): ToolEvidence {
    return {
      tool: '今日安排',
      detail: state.scheduleText
    };
  }

  static queryLocation(state: AppState, coord: Coord | undefined): ToolEvidence {
    if (coord === undefined) {
      return {
        tool: '当前位置',
        detail: state.permissionGranted
          ? '定位暂不可用，按手动场景'
          : '定位未授权，按手动场景'
      };
    }
    const meters: number = Math.round(LocationService.distanceMeters(coord, DORM_LAT, DORM_LON));
    const fence: string = meters > DORM_RADIUS_M ? '已离开宿舍围栏' : '还在宿舍围栏内';
    return {
      tool: '当前位置',
      detail: fence + '，距宿舍约 ' + meters + ' 米'
    };
  }

  static queryEssentials(destination: string): ToolEvidence {
    const templates = placeTemplates();
    for (const tpl of templates) {
      if (destination.includes(tpl.place)) {
        const names: string[] = [];
        for (const item of tpl.items) {
          names.push(item.name);
        }
        return {
          tool: '地点模板',
          detail: tpl.place + '要带：' + names.join('、')
        };
      }
    }
    return {
      tool: '地点模板',
      detail: '按默认常备清单来'
    };
  }

  static queryDeviceState(state: AppState): ToolEvidence {
    const notify: string = state.notificationEnabled ? '通知已开' : '通知未开';
    const scene: string = state.sceneMode === 'dorm' ? '在宿舍' : '已出门';
    const locate: string = state.locationKnown ? '定位可用' : '定位不可用';
    return {
      tool: '设备状态',
      detail: notify + '，' + scene + '，' + locate
    };
  }
}
