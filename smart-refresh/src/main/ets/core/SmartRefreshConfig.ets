import { SmartRefreshState } from './SmartRefreshState';

/**
 * Layout configuration, aligned with SmartRefreshLayout attributes:
 * - headerMaxDragRate / footerMaxDragRate: max drag = rate * header/footer height
 * - maxDrag: absolute max drag override
 * - refreshTriggerRate / loadMoreTriggerRate: release trigger ratio
 * - dragDamping: extra damping applied to drag distance
 * - autoRefresh/autoLoadMore: trigger automatically on first layout
 */
@Observed
export class SmartRefreshConfig {
  headerMaxDragRate: number = 2.0;
  footerMaxDragRate: number = 2.0;
  maxDrag: number = 0; // 0 means no override, use rate * height
  refreshTriggerRate: number = 0.85;
  loadMoreTriggerRate: number = 0.85;
  /** Extra damping factor for drag distance, 1.0 means linear follow */
  dragDamping: number = 1.0;
  headerHeight: number = 60;
  footerHeight: number = 60;
  /** Duration for open/close animations */
  animationDuration: number = 300;
  autoRefresh: boolean = false;
  autoLoadMore: boolean = false;

  maxHeaderDrag(): number {
    if (this.maxDrag > 0) {
      return this.maxDrag;
    }
    return Math.max(this.headerHeight, 1) * this.headerMaxDragRate;
  }

  maxFooterDrag(): number {
    if (this.maxDrag > 0) {
      return this.maxDrag;
    }
    return Math.max(this.footerHeight, 1) * this.footerMaxDragRate;
  }

  refreshTriggerHeight(): number {
    return Math.max(this.headerHeight, 1) * this.refreshTriggerRate;
  }

  loadMoreTriggerHeight(): number {
    return Math.max(this.footerHeight, 1) * this.loadMoreTriggerRate;
  }
}

/**
 * Scroll position provider. The host Scrollable (Scroll/List/Grid/WaterFlow)
 * registers callbacks so the gesture core knows when content is at edge.
 */
@Observed
export class ScrollEdgeState {
  atTop: boolean = true;
  atBottom: boolean = false;
  /** Fired when edge state changes */
  onEdgeChanged: ((atTop: boolean, atBottom: boolean) => void) | null = null;

  update(atTop: boolean, atBottom: boolean): void {
    const changed = this.atTop !== atTop || this.atBottom !== atBottom;
    this.atTop = atTop;
    this.atBottom = atBottom;
    if (changed && this.onEdgeChanged != null) {
      this.onEdgeChanged(atTop, atBottom);
    }
  }
}

/**
 * Axis lock result for a gesture sequence.
 * Locked at the first Move event that passes the slop threshold,
 * stays locked until the finger is lifted.
 */
export class AxisLock {
  private static readonly SLOP: number = 8; // vp
  locked: boolean = false;
  vertical: boolean = true;
  private startX: number = 0;
  private startY: number = 0;

  onDown(x: number, y: number): void {
    this.startX = x;
    this.startY = y;
    this.locked = false;
    this.vertical = true;
  }

  /**
   * Decide axis on first Move beyond slop.
   * Returns true when this Move event is consumed for axis decision.
   */
  onMove(x: number, y: number): AxisDecision {
    if (this.locked) {
      return this.vertical ? AxisDecision.Vertical : AxisDecision.Horizontal;
    }
    const dx = Math.abs(x - this.startX);
    const dy = Math.abs(y - this.startY);
    if (dx < AxisLock.SLOP && dy < AxisLock.SLOP) {
      return AxisDecision.Pending;
    }
    this.locked = true;
    // Diagonal: the larger displacement wins
    this.vertical = dy >= dx;
    return this.vertical ? AxisDecision.Vertical : AxisDecision.Horizontal;
  }
}

export enum AxisDecision {
  Pending = 0,
  Vertical = 1,
  Horizontal = 2
}
