import { RecyclerViewAdapter, DataChange, DataOperation } from './RecyclerViewAdapter';

/**
 * IDataSource implementation bridging RecyclerViewAdapter to LazyForEach.
 * Forwards granular notify operations, keeping lazy rendering.
 */
@Observed
export class AdapterDataSource<T> implements IDataSource {
  private adapter: RecyclerViewAdapter<T> | null = null;
  private listeners: Set<DataChangeListener> = new Set<DataChangeListener>();
  private adapterListener: (change: DataChange) => void =
    (change: DataChange) => this.forward(change);

  attach(adapter: RecyclerViewAdapter<T>): void {
    if (this.adapter != null) {
      this.adapter.unregisterDataListener(this.adapterListener);
    }
    this.adapter = adapter;
    this.adapter.registerDataListener(this.adapterListener);
    this.notifyReload();
  }

  detach(): void {
    if (this.adapter != null) {
      this.adapter.unregisterDataListener(this.adapterListener);
      this.adapter = null;
    }
  }

  totalCount(): number {
    return this.adapter != null ? this.adapter.totalCount() : 0;
  }

  getData(index: number): T | null {
    return this.adapter != null ? this.adapter.getItem(index) : null;
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    this.listeners.add(listener);
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    this.listeners.delete(listener);
  }

  private forward(change: DataChange): void {
    this.listeners.forEach((listener: DataChangeListener) => {
      switch (change.operation) {
        case DataOperation.Reload:
          listener.onDataReloaded();
          break;
        case DataOperation.Insert:
          if (change.count === 1) {
            listener.onDataAdd(change.index);
          } else {
            listener.onDataReloaded();
          }
          break;
        case DataOperation.Change:
          if (change.count === 1) {
            listener.onDataChange(change.index);
          } else {
            listener.onDataReloaded();
          }
          break;
        case DataOperation.Remove:
          if (change.count === 1) {
            listener.onDataDelete(change.index);
          } else {
            listener.onDataReloaded();
          }
          break;
      }
    });
  }

  private notifyReload(): void {
    this.listeners.forEach((listener: DataChangeListener) => {
      listener.onDataReloaded();
    });
  }
}
