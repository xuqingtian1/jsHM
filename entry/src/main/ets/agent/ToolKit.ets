import { ToolEvidence } from '../model/DataTypes';
import { AppState } from '../model/ChecklistStore';
import { DORM_LAT, DORM_LON, placeTemplates } from '../model/Templates';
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
        detail: state.locationText + '，定位不可用，可手动切换'
      };
    }
    const meters: number = Math.round(LocationService.distanceMeters(coord, DORM_LAT, DORM_LON));
    const fence: string = meters > 120 ? '已离开宿舍围栏' : '还在宿舍围栏内';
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
    const status: string = state.permissionGranted ? '定位已授权' : '手动场景';
    return {
      tool: '设备状态',
      detail: status + '，多端同步接口已预留'
    };
  }
}
