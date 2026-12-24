import { AppState, dormLocationText, UNKNOWN_LOCATION_TEXT } from '../model/ChecklistStore';
import { NotificationService } from './NotificationService';

export class ReminderFlow {
  static async goOut(state: AppState, notifier: NotificationService, locationText: string): Promise<string> {
    state.setScene('out', locationText);
    const names: string[] = state.remainingNames();
    if (names.length === 0) {
      return '齐了，走吧';
    }
    const sent: boolean = await notifier.publish(
      '还剩 ' + names.length + ' 样',
      names.slice(0, 3).join('、') + '别忘带'
    );
    return sent ? ('还剩 ' + names.length + ' 样，已发通知') : ('还剩 ' + names.length + ' 样，通知未发出');
  }

  static async backDorm(state: AppState, notifier: NotificationService): Promise<string> {
    state.setScene('dorm', state.locationKnown ? dormLocationText() : UNKNOWN_LOCATION_TEXT);
    await notifier.cancel();
    return '回到宿舍，提醒已取消';
  }
}
