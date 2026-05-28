import { SensorManager, ImuSample } from '../service/SensorManager';
import { DetectionEngine } from '../service/DetectionEngine';
import { PaceEngine, PaceStatus, FoodCategory } from '../service/PaceEngine';

export enum SessionState {
  IDLE,
  RUNNING,
  ENDED
}

export class SessionController {
  private static instance: SessionController;

  private state: SessionState = SessionState.IDLE;
  private startTime: number = 0;
  private elapsedTime: number = 0;
  private biteTimestamps: number[] = [];

  // NEW: 5 Minute timeout for auto-ending meal
  private readonly AUTO_STOP_TIMEOUT_MS = 5 * 60 * 1000;

  private timerId: number | null = null;
  private onUpdateCallback?: (elapsedTime: number, state: SessionState, paceStatus: PaceStatus) => void;
  private sensorManager: SensorManager = SensorManager.getInstance();
  private detectionEngine: DetectionEngine = DetectionEngine.getInstance();
  private paceEngine: PaceEngine = PaceEngine.getInstance();

  private constructor() {
    this.sensorManager.setOnSampleCallback((sample) => this.onSensorSample(sample));
    this.detectionEngine.setOnBiteDetectedCallback((timestampMs) => this.onBiteDetected(timestampMs));
    this.paceEngine.setStatusCallback((status) => this.notifyUpdate());
  }

  public static getInstance(): SessionController {
    if (!SessionController.instance) {
      SessionController.instance = new SessionController();
    }
    return SessionController.instance;
  }

  public setUpdateCallback(callback: (elapsedTime: number, state: SessionState, paceStatus: PaceStatus) => void): void {
    this.onUpdateCallback = callback;
  }

  public startSession(category: FoodCategory = FoodCategory.SOLID): void {
    if (this.state === SessionState.RUNNING) return;

    this.state = SessionState.RUNNING;
    this.startTime = Date.now();
    this.elapsedTime = 0;
    this.biteTimestamps = [];

    this.timerId = setInterval(() => {
      const now = Date.now();
      this.elapsedTime = Math.floor((now - this.startTime) / 1000);
      this.paceEngine.checkRecovery(now);

      // NEW: Auto-Detect Meal End
      if (this.biteTimestamps.length > 0) {
        const timeSinceLastBite = now - this.paceEngine.getLastBiteTime();
        if (timeSinceLastBite > this.AUTO_STOP_TIMEOUT_MS) {
          console.info('PaceBite: Auto-ending meal due to 5 minutes of inactivity.');
          this.endSession();
          return;
        }
      }

      this.notifyUpdate();
    }, 1000);

    this.detectionEngine.reset();
    this.paceEngine.startMeal(category);
    this.sensorManager.start();
    this.notifyUpdate();
  }

  public endSession(): void {
    if (this.state !== SessionState.RUNNING) return;

    this.state = SessionState.ENDED;
    if (this.timerId !== null) {
      clearInterval(this.timerId);
      this.timerId = null;
    }

    this.sensorManager.stop();
    this.paceEngine.endMeal();

    console.info('PaceBite: SessionController - Session Ended');
    this.notifyUpdate();
  }

  private onSensorSample(sample: ImuSample): void {
    if (this.state === SessionState.RUNNING) {
      this.detectionEngine.onSample(sample);
    }
  }

  public onBiteDetected(timestampMs: number): void {
    if (this.state !== SessionState.RUNNING) return;

    this.biteTimestamps.push(timestampMs);
    this.paceEngine.onBite(timestampMs);
  }

  public getState(): SessionState { return this.state; }
  public getElapsedTime(): number { return this.elapsedTime; }

  private notifyUpdate(): void {
    if (this.onUpdateCallback) {
      this.onUpdateCallback(this.elapsedTime, this.state, this.paceEngine.getStatus());
    }
  }
}