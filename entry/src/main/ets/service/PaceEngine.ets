import { HapticService } from './HapticService';
import { PersistenceService } from './PersistenceService';

export enum PaceStatus {
  OBSERVING = 'Observing...',
  GOOD = 'Good Pace',
  FAST = 'Too Fast'
}

export enum FoodCategory {
  SOLID = 'Solid Food',
  SOUP = 'Soup/Liquid'
}

export class PaceEngine {
  private static instance: PaceEngine;

  private currentCategory: FoodCategory = FoodCategory.SOLID;
  private currentHardMinMs: number = 4000;
  private currentAlpha: number = 0.8;

  private readonly SOLID_MIN_MS = 4000;
  private readonly SOLID_DEFAULT_BASELINE = 12000;
  private readonly SOLID_ALPHA = 0.8;

  private readonly SOUP_MIN_MS = 1500;
  private readonly SOUP_DEFAULT_BASELINE = 2500;
  private readonly SOUP_ALPHA = 0.6;

  private readonly SLOWDOWN_FACTOR = 1.2;
  private readonly MIN_BITES_FOR_MEAL_BASELINE = 3;

  private activeLongTermBaselineMs: number = 12000;
  private currentMealIntervals: number[] = [];
  private lastBiteTime: number = 0;
  private currentStatus: PaceStatus = PaceStatus.OBSERVING;

  private consecutiveFastBites: number = 0;

  private hapticService: HapticService = HapticService.getInstance();
  private persistenceService: PersistenceService = PersistenceService.getInstance();
  private onStatusChange?: (status: PaceStatus) => void;

  private constructor() {}

  public static getInstance(): PaceEngine {
    if (!PaceEngine.instance) {
      PaceEngine.instance = new PaceEngine();
    }
    return PaceEngine.instance;
  }

  public setStatusCallback(callback: (status: PaceStatus) => void): void {
    this.onStatusChange = callback;
  }

  public startMeal(category: FoodCategory): void {
    this.currentCategory = category;
    this.currentMealIntervals = [];
    this.lastBiteTime = 0;
    this.consecutiveFastBites = 0;

    if (category === FoodCategory.SOUP) {
      this.currentHardMinMs = this.SOUP_MIN_MS;
      this.currentAlpha = this.SOUP_ALPHA;
      this.activeLongTermBaselineMs = this.persistenceService.getBaseline(category) || this.SOUP_DEFAULT_BASELINE;
    } else {
      this.currentHardMinMs = this.SOLID_MIN_MS;
      this.currentAlpha = this.SOLID_ALPHA;
      this.activeLongTermBaselineMs = this.persistenceService.getBaseline(category) || this.SOLID_DEFAULT_BASELINE;
    }

    this.updateStatus(PaceStatus.OBSERVING);
  }

  public endMeal(): void {
    if (this.currentMealIntervals.length > 0) {
      const mealMedian = this.calculateMedian(this.currentMealIntervals);
      this.activeLongTermBaselineMs = (0.8 * this.activeLongTermBaselineMs) + (0.2 * mealMedian);
      this.persistenceService.saveBaseline(this.currentCategory, this.activeLongTermBaselineMs);
    }
  }

  public onBite(timestampMs: number): void {
    if (this.lastBiteTime === 0) {
      this.lastBiteTime = timestampMs;
      this.updateStatus(PaceStatus.OBSERVING);
      return;
    }

    const interval = timestampMs - this.lastBiteTime;
    this.lastBiteTime = timestampMs;
    this.currentMealIntervals.push(interval);

    if (this.checkIfTooFast(interval)) {
      this.consecutiveFastBites++;
      if (this.consecutiveFastBites >= 2) {
        this.updateStatus(PaceStatus.FAST);
        this.hapticService.warnFast();
      } else {
        // Strike 1 is forgiven. Keep UI on Good Pace.
        this.updateStatus(PaceStatus.GOOD);
      }
    } else {
      this.consecutiveFastBites = 0;
      this.updateStatus(PaceStatus.GOOD);
    }
  }

  public checkRecovery(nowMs: number): void {
    if (this.currentStatus !== PaceStatus.FAST || this.lastBiteTime === 0) return;
    const timeSinceLastBite = nowMs - this.lastBiteTime;

    if (timeSinceLastBite >= this.getCurrentWarningThreshold()) {
      this.consecutiveFastBites = 0;
      this.updateStatus(PaceStatus.GOOD);
    }
  }

  private getDynamicBaseline(): number {
    const biteCount = this.currentMealIntervals.length;
    const maxBitesForScaling = 20;
    const progress = Math.min(biteCount / maxBitesForScaling, 1.0);
    const dynamicScale = 0.8 + (0.3 * progress);
    return this.activeLongTermBaselineMs * dynamicScale;
  }

  private getCurrentWarningThreshold(): number {
    let effectiveBaseline = this.getDynamicBaseline();

    if (this.currentMealIntervals.length >= this.MIN_BITES_FOR_MEAL_BASELINE) {
      const mealBaseline = this.calculateMedian(this.currentMealIntervals.slice(-5));
      effectiveBaseline = (0.7 * mealBaseline) + (0.3 * effectiveBaseline);
    }

    const targetInterval = effectiveBaseline * this.SLOWDOWN_FACTOR;
    return Math.max(targetInterval * this.currentAlpha, this.currentHardMinMs);
  }

  private checkIfTooFast(intervalMs: number): boolean {
    if (intervalMs < this.currentHardMinMs) return true;
    return intervalMs < this.getCurrentWarningThreshold();
  }

  private calculateMedian(values: number[]): number {
    if (values.length === 0) return 0;
    const sorted = [...values].sort((a, b) => a - b);
    const mid = Math.floor(sorted.length / 2);
    return sorted.length % 2 !== 0 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2;
  }

  private updateStatus(status: PaceStatus): void {
    if (this.currentStatus !== status) {
      this.currentStatus = status;
      if (this.onStatusChange) {
        this.onStatusChange(status);
      }
    }
  }

  public getStatus(): PaceStatus { return this.currentStatus; }
  public getLastBiteTime(): number { return this.lastBiteTime; }
}