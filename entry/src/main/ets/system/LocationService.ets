import abilityAccessCtrl from '@ohos.abilityAccessCtrl';
import geoLocationManager from '@ohos.geoLocationManager';
import { BusinessError } from '@ohos.base';
import common from '@ohos.app.ability.common';
import hilog from '@ohos.hilog';
import { DORM_LAT, DORM_LON, DORM_RADIUS_M } from '../model/Templates';

export interface Coord {
  latitude: number;
  longitude: number;
}

export interface LocationStartResult {
  granted: boolean;
  located: boolean;
}

export class LocationService {
  private callback: Callback<geoLocationManager.Location> | undefined = undefined;
  private listening: boolean = false;

  async requestPermission(context: common.Context): Promise<boolean> {
    try {
      const atManager: abilityAccessCtrl.AtManager = abilityAccessCtrl.createAtManager();
      const result = await atManager.requestPermissionsFromUser(
        context, ['ohos.permission.APPROXIMATELY_LOCATION']);
      return result.authResults.length > 0 && result.authResults[0] === 0;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(0xDA01, 'LocationService', 'permission failed: %{public}d', err.code);
      return false;
    }
  }

  async start(context: common.Context, onCoord: (coord: Coord) => void): Promise<LocationStartResult> {
    const granted: boolean = await this.requestPermission(context);
    if (!granted) {
      return { granted: false, located: false };
    }
    try {
      const single: geoLocationManager.SingleLocationRequest = {
        locatingPriority: geoLocationManager.LocatingPriority.PRIORITY_ACCURACY,
        locatingTimeoutMs: 5000
      };
      const loc: geoLocationManager.Location = await geoLocationManager.getCurrentLocation(single);
      onCoord({ latitude: loc.latitude, longitude: loc.longitude });

      if (!this.listening) {
        this.callback = (changed: geoLocationManager.Location): void => {
          onCoord({ latitude: changed.latitude, longitude: changed.longitude });
        };
        const continuous: geoLocationManager.LocationRequest = {};
        geoLocationManager.on('locationChange', continuous, this.callback);
        this.listening = true;
      }
      return { granted: true, located: true };
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.warn(0xDA01, 'LocationService', 'location unavailable: %{public}d', err.code);
      return { granted: true, located: false };
    }
  }

  stop(): void {
    if (this.listening && this.callback !== undefined) {
      geoLocationManager.off('locationChange', this.callback);
      this.listening = false;
      this.callback = undefined;
      hilog.info(0xDA01, 'LocationService', 'location listener released');
    }
  }

  static distanceMeters(a: Coord, lat: number, lon: number): number {
    const r: number = 6371000;
    const dLat: number = (lat - a.latitude) * Math.PI / 180;
    const dLon: number = (lon - a.longitude) * Math.PI / 180;
    const s: number = Math.sin(dLat / 2) * Math.sin(dLat / 2) +
      Math.cos(a.latitude * Math.PI / 180) * Math.cos(lat * Math.PI / 180) *
      Math.sin(dLon / 2) * Math.sin(dLon / 2);
    return 2 * r * Math.asin(Math.min(1, Math.sqrt(s)));
  }

  static isOutsideDorm(coord: Coord): boolean {
    return LocationService.distanceMeters(coord, DORM_LAT, DORM_LON) > DORM_RADIUS_M;
  }
}
