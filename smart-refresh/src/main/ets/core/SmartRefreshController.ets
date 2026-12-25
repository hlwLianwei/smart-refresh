import { SmartRefreshState } from './SmartRefreshState';

/**
 * Controller for SmartRefreshLayout and RecyclerView.
 * Mirrors SmartRefreshLayout's RefreshKernel / programmatic API:
 * finishRefresh, finishLoadMore, autoRefresh, autoLoadMore,
 * setNoMoreData, resetNoMoreData, setEnableRefresh, setEnableLoadMore.
 */
@Observed
export class SmartRefreshController {
  /** Bound by the layout component at attach time */
  stateHandler: ((state: SmartRefreshState, motion: number, success: boolean) => void) | null = null;
  autoHandler: ((action: number, duration: number) => void) | null = null;
  enableHandler: ((refresh: boolean, loadMore: boolean) => void) | null = null;
  noMoreHandler: ((noMore: boolean) => void) | null = null;

  /** No more data flag (footer shows "no more" and load gesture disabled) */
  noMoreData: boolean = false;

  /** Wired by SmartRefreshLayout at attach: routes edge reports into the layout */
  edgeReporter: ((atTop: boolean, atBottom: boolean) => void) | null = null;

  /**
   * Page-facing: report the scroll edges of the wrapped content
   * (top = can pull down, bottom = can pull up). In mixed use, forward the
   * inner list edges here so the outer layout gates its gestures correctly.
   */
  reportEdge(atTop: boolean, atBottom: boolean): void {
    if (this.edgeReporter != null) {
      this.edgeReporter(atTop, atBottom);
    }
  }

  /**
   * Finish refreshing. Header closes.
   * @param success reserved for header display of result state
   * @param delay ms before closing, aligned with SmartRefreshLayout
   */
  finishRefresh(success: boolean = true, delay: number = 0): void {
    if (this.stateHandler != null) {
      if (delay > 0) {
        setTimeout(() => {
          this.stateHandler!(SmartRefreshState.RefreshFinish, -1, success);
        }, delay);
      } else {
        this.stateHandler(SmartRefreshState.RefreshFinish, -1, success);
      }
    }
  }

  /**
   * Finish loading more. Footer closes.
   */
  finishLoadMore(success: boolean = true, delay: number = 0): void {
    if (this.stateHandler != null) {
      if (delay > 0) {
        setTimeout(() => {
          this.stateHandler!(SmartRefreshState.LoadFinish, -1, success);
        }, delay);
      } else {
        this.stateHandler(SmartRefreshState.LoadFinish, -1, success);
      }
    }
  }

  /** Trigger refresh programmatically, aligned with autoRefresh() */
  autoRefresh(duration: number = 300): void {
    if (this.autoHandler != null) {
      this.autoHandler(2, duration);
    }
  }

  /** Trigger load more programmatically, aligned with autoLoadMore() */
  autoLoadMore(duration: number = 300): void {
    if (this.autoHandler != null) {
      this.autoHandler(3, duration);
    }
  }

  /** Runtime enable/disable, aligned with setEnableRefresh / setEnableLoadMore */
  setEnableRefresh(enable: boolean): void {
    if (this.enableHandler != null) {
      this.enableHandler(enable, true);
    }
  }

  setEnableLoadMore(enable: boolean): void {
    if (this.enableHandler != null) {
      this.enableHandler(true, enable);
    }
  }

  /** Aligned with setNoMoreData(true): footer turns into "no more" state */
  setNoMoreData(noMore: boolean): void {
    this.noMoreData = noMore;
    if (this.noMoreHandler != null) {
      this.noMoreHandler(noMore);
    }
  }

  /** Aligned with resetNoMoreData() */
  resetNoMoreData(): void {
    this.setNoMoreData(false);
  }
}
