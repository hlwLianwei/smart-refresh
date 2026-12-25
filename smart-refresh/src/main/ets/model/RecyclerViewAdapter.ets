/**
 * Data source for RecyclerView, ported from RecyclerView.Adapter +
 * RecyclerView.AdapterDataObservable notify semantics.
 *
 * Wrap your data with notifyXXX calls; LazyForEach re-renders only changed
 * items, aligned with notifyDataSetChanged / notifyItemInserted granularity.
 */
export type OnDataChangedListener = (change: DataChange) => void;

export enum DataOperation {
  Reload = 0,
  Insert = 1,
  Change = 2,
  Remove = 3
}

export class DataChange {
  operation: DataOperation = DataOperation.Reload;
  index: number = -1;
  count: number = 0;
}

export abstract class RecyclerViewAdapter<T> {
  private listeners: Set<OnDataChangedListener> = new Set<OnDataChangedListener>();

  /** Total item count (RecyclerView.Adapter.getItemCount) */
  public abstract totalCount(): number;

  /** Item data at index (RecyclerView.Adapter.onBindViewHolder data) */
  public abstract getItem(index: number): T | null;

  registerDataListener(listener: OnDataChangedListener): void {
    this.listeners.add(listener);
  }

  unregisterDataListener(listener: OnDataChangedListener): void {
    this.listeners.delete(listener);
  }

  private notify(op: DataOperation, index: number, count: number): void {
    const change: DataChange = new DataChange();
    change.operation = op;
    change.index = index;
    change.count = count;
    this.listeners.forEach((listener: OnDataChangedListener) => {
      listener(change);
    });
  }

  /** Aligned with notifyDataSetChanged */
  notifyDataSetChanged(): void {
    this.notify(DataOperation.Reload, -1, 0);
  }

  /** Aligned with notifyItemChanged(position) */
  notifyItemChanged(position: number): void {
    this.notify(DataOperation.Change, position, 1);
  }

  /** Aligned with notifyItemRangeChanged(positionStart, itemCount) */
  notifyItemRangeChanged(positionStart: number, itemCount: number): void {
    this.notify(DataOperation.Change, positionStart, itemCount);
  }

  /** Aligned with notifyItemInserted(position) */
  notifyItemInserted(position: number): void {
    this.notify(DataOperation.Insert, position, 1);
  }

  /** Aligned with notifyItemRangeInserted(positionStart, itemCount) */
  notifyItemRangeInserted(positionStart: number, itemCount: number): void {
    this.notify(DataOperation.Insert, positionStart, itemCount);
  }

  /** Aligned with notifyItemRemoved(position) */
  notifyItemRemoved(position: number): void {
    this.notify(DataOperation.Remove, position, 1);
  }

  /** Aligned with notifyItemRangeRemoved(positionStart, itemCount) */
  notifyItemRangeRemoved(positionStart: number, itemCount: number): void {
    this.notify(DataOperation.Remove, positionStart, itemCount);
  }
}

/**
 * Ready-made adapter over a plain array, mirrors the common Kotlin pattern:
 *   val adapter = QueryRegisterAdapter(null)
 *   adapter.mData = list
 *   adapter.notifyDataSetChanged()
 */
export class SimpleAdapter<T> extends RecyclerViewAdapter<T> {
  public items: Array<T> = new Array<T>();

  constructor(items: Array<T> | null = null) {
    super();
    if (items != null) {
      this.items = items;
    }
  }

  public totalCount(): number {
    return this.items.length;
  }

  public getItem(index: number): T | null {
    if (index < 0 || index >= this.items.length) {
      return null;
    }
    return this.items[index];
  }

  /** Replace whole list (mData = xxx then notifyDataSetChanged) */
  setData(items: Array<T>): void {
    this.items = items;
    this.notifyDataSetChanged();
  }

  /** Append page data, granular notifyItemRangeInserted */
  append(items: Array<T>): void {
    const start: number = this.items.length;
    for (let i = 0; i < items.length; i++) {
      this.items.push(items[i]);
    }
    if (items.length > 0) {
      this.notifyItemRangeInserted(start, items.length);
    }
  }

  clear(): void {
    this.items = new Array<T>();
    this.notifyDataSetChanged();
  }
}
