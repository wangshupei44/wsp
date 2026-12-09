import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Constants } from '../common/Types';

export interface EventRecord {
  nodeId: string;
  action: string;
  trustAfter: number;
  createdAt: number;
}

/**
 * 事件日志：记录每个节点的执行顺序与当时信任值，用于复盘。
 * 写日志失败只打 hilog，不阻断主流程。
 */
export class EventLogRepo {
  private store: relationalStore.RdbStore | null = null;
  private memory: EventRecord[] = [];

  async init(context: common.UIAbilityContext): Promise<void> {
    try {
      const config: relationalStore.StoreConfig = {
        name: Constants.DB_NAME,
        securityLevel: relationalStore.SecurityLevel.S1
      };
      const store = await relationalStore.getRdbStore(context, config);
      const sql = 'CREATE TABLE IF NOT EXISTS ' + Constants.TB_EVENT +
        ' (id INTEGER PRIMARY KEY AUTOINCREMENT, slot INTEGER NOT NULL,' +
        ' node_id TEXT NOT NULL, action TEXT NOT NULL,' +
        ' trust_after INTEGER NOT NULL, created_at INTEGER NOT NULL)';
      await store.executeSql(sql);
      this.store = store;
    } catch (err) {
      const e = err as BusinessError;
      hilog.error(Constants.LOG_DOMAIN_DATA, 'EventLogRepo', 'rdb unavailable: %{public}s', e.message);
      this.store = null;
    }
  }

  async append(slot: number, rec: EventRecord): Promise<number> {
    const store = this.store;
    if (store === null) {
      this.memory.push(rec);
      return this.memory.length;
    }
    try {
      const vb: relationalStore.ValuesBucket = {
        'slot': slot,
        'node_id': rec.nodeId,
        'action': rec.action,
        'trust_after': rec.trustAfter,
        'created_at': rec.createdAt
      };
      const rowId = await store.insert(Constants.TB_EVENT, vb);
      return rowId;
    } catch (err) {
      const e = err as BusinessError;
      hilog.error(Constants.LOG_DOMAIN_DATA, 'EventLogRepo', 'append failed: %{public}s', e.message);
      this.memory.push(rec);
      return -1;
    }
  }

  async recent(slot: number, limit: number): Promise<EventRecord[]> {
    const store = this.store;
    const list: EventRecord[] = [];
    if (store === null) {
      const start = Math.max(0, this.memory.length - limit);
      return this.memory.slice(start);
    }
    try {
      const predicates = new relationalStore.RdbPredicates(Constants.TB_EVENT);
      predicates.equalTo('slot', slot);
      predicates.orderByDesc('id');
      predicates.limitAs(limit);
      const rs = await store.query(predicates, ['node_id', 'action', 'trust_after', 'created_at']);
      while (rs.goToNextRow()) {
        list.push({
          nodeId: rs.getString(rs.getColumnIndex('node_id')),
          action: rs.getString(rs.getColumnIndex('action')),
          trustAfter: rs.getLong(rs.getColumnIndex('trust_after')),
          createdAt: rs.getLong(rs.getColumnIndex('created_at'))
        });
      }
      rs.close();
    } catch (err) {
      const e = err as BusinessError;
      hilog.error(Constants.LOG_DOMAIN_DATA, 'EventLogRepo', 'query failed: %{public}s', e.message);
    }
    return list;
  }

  async clearSlot(slot: number): Promise<void> {
    this.memory = [];
    const store = this.store;
    if (store === null) {
      return;
    }
    const predicates = new relationalStore.RdbPredicates(Constants.TB_EVENT);
    predicates.equalTo('slot', slot);
    await store.delete(predicates);
  }
}
