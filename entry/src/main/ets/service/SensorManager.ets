import { sensor } from '@kit.SensorServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';

export interface ImuSample {
  t: number; // timestamp in ms
  ax: number; ay: number; az: number;
  gx: number; gy: number; gz: number;
}

export interface Vector3 {
  x: number;
  y: number;
  z: number;
}

export class SensorManager {
  private static instance: SensorManager;

  // OPTIMIZATION: Reduced from 40Hz (25ms) to 25Hz (40ms) to save smartwatch battery
  private readonly SAMPLE_INTERVAL_NS = 40000000;
  private readonly BUFFER_SIZE = 75; // 25Hz * 3 seconds

  private ringBuffer: ImuSample[] = [];
  private writeIndex: number = 0;

  private latestAccel: Vector3 = { x: 0, y: 0, z: 0 };
  private latestGyro: Vector3 = { x: 0, y: 0, z: 0 };

  private isStreaming: boolean = false;
  private onSampleCallback?: (sample: ImuSample) => void;

  private constructor() {
    for (let i = 0; i < this.BUFFER_SIZE; i++) {
      this.ringBuffer.push({ t: 0, ax: 0, ay: 0, az: 0, gx: 0, gy: 0, gz: 0 });
    }
  }

  public static getInstance(): SensorManager {
    if (!SensorManager.instance) {
      SensorManager.instance = new SensorManager();
    }
    return SensorManager.instance;
  }

  public setOnSampleCallback(callback: (sample: ImuSample) => void): void {
    this.onSampleCallback = callback;
  }

  public start(): void {
    if (this.isStreaming) return;

    try {
      sensor.on(sensor.SensorId.ACCELEROMETER, (data) => {
        this.latestAccel.x = data.x;
        this.latestAccel.y = data.y;
        this.latestAccel.z = data.z;
        this.processNewData();
      }, { interval: this.SAMPLE_INTERVAL_NS });

      sensor.on(sensor.SensorId.GYROSCOPE, (data) => {
        this.latestGyro.x = data.x;
        this.latestGyro.y = data.y;
        this.latestGyro.z = data.z;
      }, { interval: this.SAMPLE_INTERVAL_NS });

      this.isStreaming = true;
      console.info('PaceBite: SensorManager - Started streaming at 25Hz');
    } catch (err) {
      const error = err as BusinessError;
      console.error(`PaceBite: SensorManager - Failed to start sensors. Code: ${error.code}`);
    }
  }

  public stop(): void {
    if (!this.isStreaming) return;
    try {
      sensor.off(sensor.SensorId.ACCELEROMETER);
      sensor.off(sensor.SensorId.GYROSCOPE);
      this.isStreaming = false;
      console.info('PaceBite: SensorManager - Stopped streaming');
    } catch (err) {
      const error = err as BusinessError;
      console.error(`PaceBite: SensorManager - Failed to stop sensors. Code: ${error.code}`);
    }
  }

  private processNewData(): void {
    const now = Date.now();
    const sample: ImuSample = {
      t: now,
      ax: this.latestAccel.x, ay: this.latestAccel.y, az: this.latestAccel.z,
      gx: this.latestGyro.x, gy: this.latestGyro.y, gz: this.latestGyro.z
    };

    this.ringBuffer[this.writeIndex] = sample;
    this.writeIndex = (this.writeIndex + 1) % this.BUFFER_SIZE;

    if (this.onSampleCallback) {
      this.onSampleCallback(sample);
    }
  }

  public getBuffer(): ImuSample[] {
    const ordered: ImuSample[] = [];
    for (let i = 0; i < this.BUFFER_SIZE; i++) {
      const index = (this.writeIndex + i) % this.BUFFER_SIZE;
      ordered.push(this.ringBuffer[index]);
    }
    return ordered;
  }
}