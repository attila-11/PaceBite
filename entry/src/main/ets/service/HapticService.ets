import vibrator from '@ohos.vibrator';

export class HapticService {
  private static instance: HapticService;
  private lastWarnTime: number = 0;
  private readonly DEBOUNCE_MS = 3000; // Don't spam the user's wrist

  private constructor() {}

  public static getInstance(): HapticService {
    if (!HapticService.instance) {
      HapticService.instance = new HapticService();
    }
    return HapticService.instance;
  }

  public warnFast(): void {
    const now = Date.now();
    // Prevent overlapping vibrations if PaceEngine triggers rapidly
    if (now - this.lastWarnTime < this.DEBOUNCE_MS) return;
    this.lastWarnTime = now;

    try {
      // Fire a short, sharp double-tap
      vibrator.startVibration({
        type: 'time',
        duration: 150,
      }, {
        id: 0,
        usage: 'alarm'
      }).then(() => {
        setTimeout(() => {
          vibrator.startVibration({ type: 'time', duration: 150 }, { id: 0, usage: 'alarm' });
        }, 250);
      });
      console.info('PaceBite: HapticService - VIBRATED (Too Fast!)');
    } catch (err) {
      console.error(`PaceBite: HapticService - Vibration failed: ${JSON.stringify(err)}`);
    }
  }
}