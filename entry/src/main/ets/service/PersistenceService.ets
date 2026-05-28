import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';

export class PersistenceService {
  private static instance: PersistenceService;

  private readonly STORE_NAME = 'pacebite_baselines';
  private readonly KEY_SOLID_BASELINE = 'solidBaselineMs';
  private readonly KEY_SOUP_BASELINE = 'soupBaselineMs';

  private store?: preferences.Preferences;
  private solidBaseline: number | null = null;
  private soupBaseline: number | null = null;

  private constructor() {}

  public static getInstance(): PersistenceService {
    if (!PersistenceService.instance) {
      PersistenceService.instance = new PersistenceService();
    }
    return PersistenceService.instance;
  }

  public initialize(context: common.Context): void {
    try {
      this.store = preferences.getPreferencesSync(context, { name: this.STORE_NAME });
      const solid = this.store.getSync(this.KEY_SOLID_BASELINE, 0);
      const soup = this.store.getSync(this.KEY_SOUP_BASELINE, 0);

      this.solidBaseline = typeof solid === 'number' && solid > 0 ? solid : null;
      this.soupBaseline = typeof soup === 'number' && soup > 0 ? soup : null;
    } catch (err) {
      console.error(`PaceBite: PersistenceService - Failed to load preferences: ${JSON.stringify(err)}`);
    }
  }

  public getBaseline(category: string): number | null {
    return category === 'Soup/Liquid' ? this.soupBaseline : this.solidBaseline;
  }

  public saveBaseline(category: string, value: number): void {
    const key = category === 'Soup/Liquid' ? this.KEY_SOUP_BASELINE : this.KEY_SOLID_BASELINE;

    if (category === 'Soup/Liquid') {
      this.soupBaseline = value;
    } else {
      this.solidBaseline = value;
    }

    try {
      this.store?.putSync(key, value);
      this.store?.flushSync();
      console.info(`PaceBite: PersistenceService - Saved ${category} baseline at ${value}ms`);
    } catch (err) {
      console.error(`PaceBite: PersistenceService - Failed to save baseline: ${JSON.stringify(err)}`);
    }
  }
}
