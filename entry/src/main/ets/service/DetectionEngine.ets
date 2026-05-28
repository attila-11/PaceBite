import { ImuSample } from './SensorManager';

enum GestureState {
  IDLE,
  LIFTING,
  PAUSED_AT_MOUTH,
  RETURNING
}

export class DetectionEngine {
  private static instance: DetectionEngine;

  private readonly GYRO_MOVEMENT_THRESHOLD = 0.8;
  private readonly GYRO_REST_THRESHOLD = 0.4;

  // The Arm Pitch (Tilt) requirement is now super relaxed.
  // It just ensures your arm isn't pointing straight down at the floor.
  private readonly MIN_MOUTH_PITCH = 0;

  // Timing Constraints for the 3-Phase Movement
  private readonly MAX_PHASE_TIME_MS = 2500; // No single movement (lift or return) should take more than 2.5s
  private readonly MIN_PAUSE_TIME_MS = 200;  // You must pause at your mouth for at least 0.2s to eat
  private readonly MAX_PAUSE_TIME_MS = 3000; // You shouldn't hold your hand at your mouth for more than 3s

  private readonly MIN_TIME_BETWEEN_BITES = 800;

  private readonly ALPHA = 0.3;

  private currentState: GestureState = GestureState.IDLE;
  private stateEntryTime: number = 0;
  private lastBiteTime: number = 0;
  private smoothedGyro: number = 0;

  private onBiteDetected?: (timestampMs: number) => void;

  private constructor() {}

  public static getInstance(): DetectionEngine {
    if (!DetectionEngine.instance) {
      DetectionEngine.instance = new DetectionEngine();
    }
    return DetectionEngine.instance;
  }

  public setOnBiteDetectedCallback(callback: (timestampMs: number) => void): void {
    this.onBiteDetected = callback;
  }

  public reset(): void {
    this.currentState = GestureState.IDLE;
    this.stateEntryTime = 0;
    this.lastBiteTime = 0;
    this.smoothedGyro = 0;
  }

  public onSample(sample: ImuSample): void {
    const pitch = Math.atan2(sample.ay, Math.sqrt(sample.ax * sample.ax + sample.az * sample.az)) * (180 / Math.PI);
    const rawGyroMag = Math.sqrt(sample.gx * sample.gx + sample.gy * sample.gy + sample.gz * sample.gz);

    this.smoothedGyro = (this.ALPHA * rawGyroMag) + ((1 - this.ALPHA) * this.smoothedGyro);
    const now = sample.t;
    const timeInState = now - this.stateEntryTime;

    switch (this.currentState) {
      case GestureState.IDLE:
        // Look for the start of a lift movement
        if (this.smoothedGyro > this.GYRO_MOVEMENT_THRESHOLD) {
          this.transitionTo(GestureState.LIFTING, now);
        }
        break;

      case GestureState.LIFTING:
        if (timeInState > this.MAX_PHASE_TIME_MS) {
          this.transitionTo(GestureState.IDLE, now); // Took too long, probably just waving arm
        } else if (this.smoothedGyro < this.GYRO_REST_THRESHOLD) {
          // Wrist paused. Check if the arm is at least somewhat horizontal (not pointing down)
          if (pitch >= this.MIN_MOUTH_PITCH) {
            this.transitionTo(GestureState.PAUSED_AT_MOUTH, now);
          } else {
            this.transitionTo(GestureState.IDLE, now); // Paused, but pointing down (plate activity)
          }
        }
        break;

      case GestureState.PAUSED_AT_MOUTH:
        if (timeInState > this.MAX_PAUSE_TIME_MS) {
          this.transitionTo(GestureState.IDLE, now); // Held at mouth too long
        } else if (this.smoothedGyro > this.GYRO_MOVEMENT_THRESHOLD) {
          // Hand is moving again. Did they pause long enough for a bite?
          if (timeInState >= this.MIN_PAUSE_TIME_MS) {
            this.transitionTo(GestureState.RETURNING, now);
          } else {
            // Pause was too short (likely a micro-stutter while cutting food)
            this.transitionTo(GestureState.IDLE, now);
          }
        }
        break;

      case GestureState.RETURNING:
        if (timeInState > this.MAX_PHASE_TIME_MS) {
          this.transitionTo(GestureState.IDLE, now);
        } else if (this.smoothedGyro < this.GYRO_REST_THRESHOLD) {
          // Hand returned to a resting position! The full bite cycle is complete.
          if (now - this.lastBiteTime >= this.MIN_TIME_BETWEEN_BITES) {
            this.confirmBite(now);
          }
          this.transitionTo(GestureState.IDLE, now);
        }
        break;
    }
  }

  private transitionTo(newState: GestureState, now: number): void {
    this.currentState = newState;
    this.stateEntryTime = now;
  }

  private confirmBite(timestampMs: number): void {
    this.lastBiteTime = timestampMs;
    console.info(`PaceBite: DetectionEngine - Full Bite Cycle Confirmed.`);
    if (this.onBiteDetected) {
      this.onBiteDetected(timestampMs);
    }
  }
}