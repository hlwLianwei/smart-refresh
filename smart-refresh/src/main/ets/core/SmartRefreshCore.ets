import { SmartRefreshConfig, ScrollEdgeState, AxisLock, AxisDecision } from './SmartRefreshConfig';
import { SmartRefreshState, RefreshAction } from './SmartRefreshState';

/**
 * Core gesture state machine shared by SmartRefreshLayout and RecyclerView.
 *
 * Design (ported from SmartRefreshLayout's SmartDragRiseGesture + fixed mode):
 * - Content never translates. Only header/footer offset changes.
 * - The component does NOT register any gesture recognizer, so native
 *   scrolling of inner Scrollables is never intercepted.
 * - Touch events are observed read-only (onTouchEvent) and translated here.
 * - Pull-down only begins when content is at top edge; pull-up only at bottom.
 * - Axis is locked on first significant move; diagonal follows the dominant axis.
 *
 * Callbacks into UI layer are plain function fields to keep this class
 * framework independent and V1/V2 compatible.
 */
export class SmartRefreshCore {
  private config: SmartRefreshConfig;
  private edge: ScrollEdgeState;
  private axis: AxisLock = new AxisLock();

  /** Current machine state */
  state: SmartRefreshState = SmartRefreshState.None;
  /** Current header offset (>=0), footer offset (>=0) */
  headerOffset: number = 0;
  footerOffset: number = 0;

  /** Touch tracking */
  private downY: number = 0;
  private lastY: number = 0;
  private tracking: boolean = false;
  private activePointer: number = -1;
  private gestureConsumed: boolean = false; // this touch sequence drives header/footer

  /** UI wiring (set by the component) */
  onOffsetChanged: ((header: number, footer: number, state: SmartRefreshState) => void) | null = null;
  onRefresh: (() => void) | null = null;
  onLoadMore: (() => void) | null = null;
  onStateChange: ((state: SmartRefreshState) => void) | null = null;

  /** Feature switches */
  enableRefresh: boolean = true;
  enableLoadMore: boolean = true;
  /** No-more-data flag, driven by SmartRefreshController.setNoMoreData */
  noMoreData: boolean = false;

  constructor(config: SmartRefreshConfig, edge: ScrollEdgeState) {
    this.config = config;
    this.edge = edge;
  }

  // ---------- touch pipeline ----------

  onTouchDown(x: number, y: number, pointerId: number): void {
    // Primary pointer only; extra fingers do not disturb the tracking
    if (this.tracking && this.activePointer !== pointerId) {
      return;
    }
    this.activePointer = pointerId;
    this.tracking = true;
    this.gestureConsumed = false;
    this.downY = y;
    this.lastY = y;
    this.axis.onDown(x, y);
  }

  onTouchMove(x: number, y: number, pointerId: number): void {
    if (!this.tracking || this.activePointer !== pointerId) {
      return;
    }
    const decision: AxisDecision = this.axis.onMove(x, y);
    if (decision === AxisDecision.Pending) {
      this.lastY = y;
      return;
    }
    if (decision === AxisDecision.Horizontal) {
      // Horizontal swipe: fully release to native swiping (Tabs/Swiper)
      this.gestureConsumed = false;
      this.releaseDrag();
      return;
    }

    const dy = y - this.lastY;
    this.lastY = y;
    if (dy === 0) {
      return;
    }

    if (this.state === SmartRefreshState.Refreshing || this.state === SmartRefreshState.Loading) {
      // While busy, touches do not move header/footer
      return;
    }

    if (!this.gestureConsumed) {
      // Decide whether to enter pull gesture
      if (dy > 0 && this.enableRefresh && this.edge.atTop) {
        this.setState(SmartRefreshState.PullDown);
        this.gestureConsumed = true;
      } else if (dy < 0 && this.enableLoadMore && this.edge.atBottom && !this.noMoreData) {
        this.setState(SmartRefreshState.PullUp);
        this.gestureConsumed = true;
      } else {
        // Native scroll continues untouched
        return;
      }
    }

    if (this.state === SmartRefreshState.PullDown) {
      this.applyDrag(this.headerOffset + dy, 0, this.config.maxHeaderDrag(), SmartRefreshState.PullDownReleasing, this.config.refreshTriggerHeight());
    } else if (this.state === SmartRefreshState.PullUp) {
      this.applyDrag(0, this.footerOffset - dy, this.config.maxFooterDrag(), SmartRefreshState.PullUpReleasing, this.config.loadMoreTriggerHeight());
    }
  }

  onTouchUp(pointerId: number): void {
    if (!this.tracking || this.activePointer !== pointerId) {
      return;
    }
    this.tracking = false;
    this.activePointer = -1;
    const consumed = this.gestureConsumed;
    this.gestureConsumed = false;

    if (!consumed) {
      return;
    }
    if (this.state === SmartRefreshState.PullDownReleasing) {
      // Trigger refresh: header animates to fixed refresh height
      this.animateTo(this.config.headerHeight, 0, SmartRefreshState.Refreshing);
      if (this.onRefresh != null) {
        this.onRefresh();
      }
    } else if (this.state === SmartRefreshState.PullUpReleasing) {
      this.animateTo(0, this.config.footerHeight, SmartRefreshState.Loading);
      if (this.onLoadMore != null) {
        this.onLoadMore();
      }
    } else if (this.state === SmartRefreshState.PullDown || this.state === SmartRefreshState.PullUp) {
      // Below trigger height: spring back to zero
      this.animateTo(0, 0, SmartRefreshState.None);
    }
  }

  onTouchCancel(pointerId: number): void {
    if (!this.tracking || this.activePointer !== pointerId) {
      return;
    }
    this.tracking = false;
    this.activePointer = -1;
    const consumed = this.gestureConsumed;
    this.gestureConsumed = false;
    if (consumed) {
      if (this.state === SmartRefreshState.PullDownReleasing) {
        this.animateTo(this.config.headerHeight, 0, SmartRefreshState.Refreshing);
        if (this.onRefresh != null) {
          this.onRefresh();
        }
      } else if (this.state === SmartRefreshState.PullUpReleasing) {
        this.animateTo(0, this.config.footerHeight, SmartRefreshState.Loading);
        if (this.onLoadMore != null) {
          this.onLoadMore();
        }
      } else {
        this.animateTo(0, 0, SmartRefreshState.None);
      }
    }
  }

  // ---------- programmatic API ----------

  /** Controller wired entry: finish refresh / load more */
  finish(action: number): void {
    if (action === SmartRefreshState.RefreshFinish) {
      this.animateTo(0, 0, SmartRefreshState.None);
    } else if (action === SmartRefreshState.LoadFinish) {
      this.animateTo(0, 0, SmartRefreshState.None);
    }
  }

  /** Controller wired entry: autoRefresh / autoLoadMore */
  auto(action: number, duration: number): void {
    if (action === RefreshAction.AutoRefresh && this.enableRefresh) {
      this.setState(SmartRefreshState.Refreshing);
      this.animateTo(this.config.headerHeight, 0, SmartRefreshState.Refreshing, duration);
      if (this.onRefresh != null) {
        this.onRefresh();
      }
    } else if (action === RefreshAction.AutoLoadMore && this.enableLoadMore && !this.noMoreData) {
      this.setState(SmartRefreshState.Loading);
      this.animateTo(0, this.config.footerHeight, SmartRefreshState.Loading, duration);
      if (this.onLoadMore != null) {
        this.onLoadMore();
      }
    }
  }

  setNoMoreData(noMore: boolean): void {
    if (noMore && this.state === SmartRefreshState.PullUp) {
      this.animateTo(0, 0, SmartRefreshState.None);
    }
  }

  // ---------- internals ----------

  private applyDrag(header: number, footer: number, maxDrag: number, releasingState: SmartRefreshState, triggerHeight: number): void {
    // Damping: linear follow capped at maxDrag, SmartRefreshLayout-style
    let h = Math.max(0, header * this.config.dragDamping);
    let f = Math.max(0, footer * this.config.dragDamping);
    h = Math.min(h, maxDrag);
    f = Math.min(f, maxDrag);
    this.headerOffset = h;
    this.footerOffset = f;

    if (this.state === SmartRefreshState.PullDown) {
      this.state = h >= triggerHeight ? releasingState : SmartRefreshState.PullDown;
    } else if (this.state === SmartRefreshState.PullUp) {
      this.state = f >= triggerHeight ? releasingState : SmartRefreshState.PullUp;
    }
    this.notify();
  }

  /**
   * Animate offsets to target. UI layer animates translate via its own
   * animateTo when receiving the offset change with the accompanying state.
   */
  private animateTo(header: number, footer: number, state: SmartRefreshState, duration: number = -1): void {
    this.headerOffset = header;
    this.footerOffset = footer;
    this.setState(state);
    this.notify(duration);
  }

  private releaseDrag(): void {
    if (this.headerOffset > 0 || this.footerOffset > 0) {
      this.animateTo(0, 0, SmartRefreshState.None);
    }
  }

  private setState(state: SmartRefreshState): void {
    if (this.state !== state) {
      this.state = state;
      if (this.onStateChange != null) {
        this.onStateChange(state);
      }
    }
  }

  private notify(duration: number = -1): void {
    if (this.onOffsetChanged != null) {
      this.onOffsetChanged(this.headerOffset, this.footerOffset, this.state);
    }
  }
}
