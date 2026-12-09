import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Constants, SaveSnapshot, SlotMeta } from '../common/Types';
import { SaveCodec, SaveCorruptError } from './SaveCodec';

/**
 * 存档仓库：Preferences 存进度快照。
 * 写入采用“先写临时键，再覆盖正式键”，避免写到一半被系统杀掉导致半写损坏。
 */
export class SaveRepository {
  private prefs: preferences.Preferences | null = null;

  async init(context: common.UIAbilityContext): Promise<void> {
    this.prefs = await preferences.getPreferences(context, { name: Constants.PREF_NAME });
  }

  isReady(): boolean {
    return this.prefs !== null;
  }

  async save(slot: number, snap: SaveSnapshot): Promise<boolean> {
    if (slot < 1 || slot > Constants.MAX_SLOT) {
      throw new RangeError('slot must be 1..' + Constants.MAX_SLOT);
    }
    const p = this.prefs;
    if (p === null) {
      return false;
    }
    const key = Constants.KEY_SLOT_PREFIX + slot;
    const tmpKey = key + '_tmp';
    const json = SaveCodec.encode(snap);
    try {
      await p.put(tmpKey, json);
      await p.flush();
      await p.put(key, json);
      await p.flush();
      await p.delete(tmpKey);
      await p.flush();
      await this.updateMeta(slot, snap);
      return true;
    } catch (err) {
      const e = err as BusinessError;
      hilog.error(Constants.LOG_DOMAIN_DATA, 'SaveRepository', 'save failed: %{public}s', e.message);
      return false;
    }
  }

  async load(slot: number): Promise<SaveSnapshot | null> {
    const p = this.prefs;
    if (p === null) {
      return null;
    }
    const key = Constants.KEY_SLOT_PREFIX + slot;
    const value = (await p.get(key, '')) as string;
    try {
      return SaveCodec.decode(value);
    } catch (err) {
      const e = err as SaveCorruptError;
      hilog.error(Constants.LOG_DOMAIN_DATA, 'SaveRepository', 'corrupt save %{public}d: %{public}s', slot, e.message);
      return null;
    }
  }

  async remove(slot: number): Promise<void> {
    const p = this.prefs;
    if (p === null) {
      return;
    }
    await p.delete(Constants.KEY_SLOT_PREFIX + slot);
    await this.updateMeta(slot, null);
    await p.flush();
  }

  /** 存档列表：以实际存在的键为准，元信息不一致时重建 */
  async listSlots(): Promise<SlotMeta[]> {
    const slots: SlotMeta[] = [];
    const p = this.prefs;
    for (let i = 1; i <= Constants.MAX_SLOT; i++) {
      let meta: SlotMeta = {
        slot: i, used: false, phase: '', progress: 0, clueCount: 0, updatedAt: 0, endingName: ''
      };
      if (p !== null) {
        const value = (await p.get(Constants.KEY_SLOT_PREFIX + i, '')) as string;
        if (value.length > 0) {
          const snap = await this.load(i);
          if (snap !== null) {
            meta = {
              slot: i,
              used: true,
              phase: snap.phase,
              progress: SaveRepository.estimate(snap),
              clueCount: snap.clueIds.length,
              updatedAt: snap.updatedAt,
              endingName: snap.endingId
            };
          }
        }
      }
      slots.push(meta);
    }
    return slots;
  }

  private async updateMeta(slot: number, snap: SaveSnapshot | null): Promise<void> {
    const p = this.prefs;
    if (p === null) {
      return;
    }
    const all = await this.listSlotsRaw();
    const meta: SlotMeta = {
      slot: slot,
      used: snap !== null,
      phase: snap === null ? '' : snap.phase,
      progress: snap === null ? 0 : SaveRepository.estimate(snap),
      clueCount: snap === null ? 0 : snap.clueIds.length,
      updatedAt: snap === null ? 0 : snap.updatedAt,
      endingName: snap === null ? '' : snap.endingId
    };
    let found = false;
    for (let i = 0; i < all.length; i++) {
      if (all[i].slot === slot) {
        all[i] = meta;
        found = true;
      }
    }
    if (!found) {
      all.push(meta);
    }
    await p.put(Constants.KEY_SLOT_META, JSON.stringify(all));
  }

  private async listSlotsRaw(): Promise<SlotMeta[]> {
    const p = this.prefs;
    if (p === null) {
      return [];
    }
    const text = (await p.get(Constants.KEY_SLOT_META, '')) as string;
    if (text.length === 0) {
      return [];
    }
    try {
      return JSON.parse(text) as SlotMeta[];
    } catch (e) {
      return [];
    }
  }

  private static estimate(snap: SaveSnapshot): number {
    const a = Math.min(snap.clueIds.length, 7) / 7 * 40;
    const b = Math.min(snap.nodeIds.length, 12) / 12 * 40;
    const phaseMap: string[] = ['Briefing', 'Fieldwork', 'Reasoning', 'Verdict', 'Ending'];
    let idx = phaseMap.indexOf(snap.phase);
    if (idx < 0) {
      idx = 0;
    }
    return Math.round(a + b + idx / 4 * 20);
  }
}

