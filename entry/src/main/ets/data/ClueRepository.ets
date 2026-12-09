import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Constants } from '../common/Types';

export interface ClueRecord {
  clueId: string;
  state: string;
  discoveredAt: number;
}

/**
 * 线索仓库：RDB 存已得线索，供线索板按槽位查询。
 * 数据库打不开时降级为内存仓库（B-06），游戏仍可继续，只是线索板提示不可用。
 */
export class ClueRepository {
  private store: relationalStore.RdbStore | null = null;
  private degraded: boolean = false;
  private memory: ClueRecord[] = [];

  async init(context: common.UIAbilityContext): Promise<void> {
    try {
      const config: relationalStore.StoreConfig = {
        name: Constants.DB_NAME,
        securityLevel: relationalStore.SecurityLevel.S1
      };
      const store = await relationalStore.getRdbStore(context, config);
      const sql = 'CREATE TABLE IF NOT EXISTS ' + Constants.TB_CLUE +
        ' (slot INTEGER NOT NULL, clue_id TEXT NOT NULL, state TEXT NOT NULL,' +
        ' discovered_at INTEGER NOT NULL, PRIMARY KEY (slot, clue_id))';
      await store.executeSql(sql);
      this.store = store;
      this.degraded = false;
    } catch (err) {
      const e = err as BusinessError;
      hilog.error(Constants.LOG_DOMAIN_DATA, 'ClueRepo', 'rdb unavailable: %{public}s', e.message);
      this.degraded = true;
      this.store = null;
    }
  }

  isDegraded(): boolean {
    return this.degraded;
  }

  async upsert(slot: number, rec: ClueRecord): Promise<void> {
    const store = this.store;
    if (store === null) {
      this.memoryUpsert(rec);
      return;
    }
    try {
      const vb: relationalStore.ValuesBucket = {
        'slot': slot,
        'clue_id': rec.clueId,
        'state': rec.state,
        'discovered_at': rec.discoveredAt
      };
      await store.insert(Constants.TB_CLUE, vb, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
    } catch (err) {
      const e = err as BusinessError;
      hilog.error(Constants.LOG_DOMAIN_DATA, 'ClueRepo', 'insert failed: %{public}s', e.message);
      this.memoryUpsert(rec);
    }
  }

  async listBySlot(slot: number): Promise<ClueRecord[]> {
    const store = this.store;
    const list: ClueRecord[] = [];
    if (store === null) {
      return this.memory.slice(0);
    }
    try {
      const predicates = new relationalStore.RdbPredicates(Constants.TB_CLUE);
      predicates.equalTo('slot', slot);
      const rs = await store.query(predicates, ['clue_id', 'state', 'discovered_at']);
      while (rs.goToNextRow()) {
        list.push({
          clueId: rs.getString(rs.getColumnIndex('clue_id')),
          state: rs.getString(rs.getColumnIndex('state')),
          discoveredAt: rs.getLong(rs.getColumnIndex('discovered_at'))
        });
      }
      rs.close();
    } catch (err) {
      const e = err as BusinessError;
      hilog.error(Constants.LOG_DOMAIN_DATA, 'ClueRepo', 'query failed: %{public}s', e.message);
    }
    return list;
  }

  async clearSlot(slot: number): Promise<void> {
    this.memory = [];
    const store = this.store;
    if (store === null) {
      return;
    }
    const predicates = new relationalStore.RdbPredicates(Constants.TB_CLUE);
    predicates.equalTo('slot', slot);
    await store.delete(predicates);
  }

  private memoryUpsert(rec: ClueRecord): void {
    for (let i = 0; i < this.memory.length; i++) {
      if (this.memory[i].clueId === rec.clueId) {
        this.memory[i] = rec;
        return;
      }
    }
    this.memory.push(rec);
  }
}
