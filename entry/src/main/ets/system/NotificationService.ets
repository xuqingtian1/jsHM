import notificationManager from '@ohos.notificationManager';
import { BusinessError } from '@ohos.base';
import common from '@ohos.app.ability.common';
import hilog from '@ohos.hilog';

const REMINDER_ID: number = 1001;

export class NotificationService {
  static async isEnabled(): Promise<boolean> {
    try {
      return await notificationManager.isNotificationEnabled();
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.warn(0xDA02, 'NotificationService', 'query enabled failed: %{public}d', err.code);
      return false;
    }
  }

  async enable(context: common.UIAbilityContext): Promise<boolean> {
    try {
      const enabled: boolean = await notificationManager.isNotificationEnabled();
      if (enabled) {
        return true;
      }
      await notificationManager.requestEnableNotification(context);
      return await notificationManager.isNotificationEnabled();
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.warn(0xDA02, 'NotificationService', 'enable failed: %{public}d', err.code);
      return false;
    }
  }

  async publish(title: string, text: string): Promise<boolean> {
    try {
      const request: notificationManager.NotificationRequest = {
        id: REMINDER_ID,
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: title,
            text: text
          }
        }
      };
      await notificationManager.publish(request);
      return true;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.warn(0xDA02, 'NotificationService', 'publish failed: %{public}d', err.code);
      return false;
    }
  }

  async cancel(): Promise<void> {
    try {
      await notificationManager.cancel(REMINDER_ID);
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.warn(0xDA02, 'NotificationService', 'cancel failed: %{public}d', err.code);
    }
  }
}
