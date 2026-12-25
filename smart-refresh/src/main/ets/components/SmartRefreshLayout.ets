import { SmartRefreshController } from '../core/SmartRefreshController';
import { SmartRefreshConfig, ScrollEdgeState } from '../core/SmartRefreshConfig';
import { SmartRefreshCore } from '../core/SmartRefreshCore';
import { SmartRefreshState } from '../core/SmartRefreshState';
import { ClassicHeader } from '../view/ClassicHeader';
import { ClassicFooter } from '../view/ClassicFooter';

/**
 * SmartRefreshLayout for ArkUI.
 *
 * Ported from Android SmartRefreshLayout with FIXED content mode:
 * - content never translates during pull (page elements must not move)
 * - no gesture recognizer is registered: native scrolling of any inner
 *   Scroll/List/Grid/WaterFlow is untouched, zero conflicts in
 *   vertical / horizontal / diagonal directions
 *
 * Usage:
 * SmartRefreshLayout({
 *   controller: this.controller,
 *   onRefresh: () => { ... this.controller.finishRefresh() }
 * }) {
 *   // any content, e.g. Scroll() { ... } or RecyclerView(...)
 * }
 */
@Component
export struct SmartRefreshLayout {
  /** Reference-passed controller: page and layout share one instance */
  @Link controller: SmartRefreshController;
  @Prop @Watch('onSwitchChanged') enableRefresh: boolean = true;
  @Prop @Watch('onSwitchChanged') enableLoadMore: boolean = false;
  @Prop @Watch('onConfigChanged') headerMaxDragRate: number = 2.0;
  @Prop @Watch('onConfigChanged') footerMaxDragRate: number = 2.0;
  @Prop @Watch('onConfigChanged') maxDrag: number = 0;
  @Prop @Watch('onConfigChanged') refreshTriggerRate: number = 0.85;
  @Prop @Watch('onConfigChanged') loadMoreTriggerRate: number = 0.85;
  @Prop @Watch('onConfigChanged') dragDamping: number = 1.0;
  @Prop @Watch('onConfigChanged') headerHeightVp: number = 60;
  @Prop @Watch('onConfigChanged') footerHeightVp: number = 60;
  @Prop autoRefresh: boolean = false;
  @Prop autoLoadMore: boolean = false;

  /** Custom header builder (arrow function with page state closure) */
  @BuilderParam headerBuilder?: () => void;
  /** Custom footer builder */
  @BuilderParam footerBuilder?: () => void;

  /** Host callbacks */
  onRefresh: () => void = () => {};
  onLoadMore: () => void = () => {};

  /** Content builder = trailing closure or named arrow function */
  @BuilderParam content?: () => void;

  @State private headerOffset: number = 0;
  @State private footerOffset: number = 0;
  @State private refreshState: SmartRefreshState = SmartRefreshState.None;
  @State private headerVisible: boolean = false;
  @State private footerVisible: boolean = false;

  private config: SmartRefreshConfig = new SmartRefreshConfig();
  private edge: ScrollEdgeState = new ScrollEdgeState();
  private core: SmartRefreshCore | null = null;
  private touchId: number = 0;

  aboutToAppear(): void {
    this.rebuildCore();
    // Route page-side edge reports into the gesture core
    this.controller.edgeReporter = (atTop: boolean, atBottom: boolean) => {
      this.edge.update(atTop, atBottom);
    };
    // Wire controller -> core
    this.controller.stateHandler = (state: SmartRefreshState, _motion: number, _success: boolean) => {
      this.core?.finish(state);
    };
    this.controller.autoHandler = (action: number, duration: number) => {
      this.core?.auto(action, duration);
    };
    this.controller.enableHandler = (refresh: boolean, loadMore: boolean) => {
      if (this.core != null) {
        this.core.enableRefresh = refresh;
        this.core.enableLoadMore = loadMore;
      }
    };
    this.controller.noMoreHandler = (noMore: boolean) => {
      if (this.core != null) {
        this.core.setNoMoreData(noMore);
      }
    };
  }

  private rebuildCore(): void {
    this.config.headerMaxDragRate = this.headerMaxDragRate;
    this.config.footerMaxDragRate = this.footerMaxDragRate;
    this.config.maxDrag = this.maxDrag;
    this.config.refreshTriggerRate = this.refreshTriggerRate;
    this.config.loadMoreTriggerRate = this.loadMoreTriggerRate;
    this.config.dragDamping = this.dragDamping;
    this.config.headerHeight = this.headerHeightVp;
    this.config.footerHeight = this.footerHeightVp;
    this.config.autoRefresh = this.autoRefresh;
    this.config.autoLoadMore = this.autoLoadMore;
    if (this.core == null) {
      this.core = new SmartRefreshCore(this.config, this.edge);
      this.core.onOffsetChanged = (header: number, footer: number, state: SmartRefreshState) => {
        this.applyCoreOutput(header, footer, state);
      };
      this.core.onRefresh = () => {
        this.onRefresh();
      };
      this.core.onLoadMore = () => {
        this.onLoadMore();
      };
      this.core.enableRefresh = this.enableRefresh;
      this.core.enableLoadMore = this.enableLoadMore;
    }
  }

  onSwitchChanged(): void {
    if (this.core != null) {
      this.core.enableRefresh = this.enableRefresh;
      this.core.enableLoadMore = this.enableLoadMore;
    }
  }

  onConfigChanged(): void {
    this.rebuildCore();
  }

  /**
   * Edge reporting: host page calls this from Scroller callbacks so the
   * pull gesture only starts when the content is at the top edge.
   */
  reportEdge(atTop: boolean, atBottom: boolean): void {
    this.edge.update(atTop, atBottom);
  }

  /** Touch pipeline: called from the transparent observer layer */
  dispatchTouch(type: number, x: number, y: number): void {
    if (this.core == null) {
      return;
    }
    if (type === 0) { // TouchType.Down
      this.touchId++;
      this.core.onTouchDown(x, y, this.touchId);
    } else if (type === 1) { // TouchType.Move
      this.core.onTouchMove(x, y, this.touchId);
    } else if (type === 2) { // TouchType.Up
      this.core.onTouchUp(this.touchId);
    } else if (type === 3) { // TouchType.Cancel
      this.core.onTouchCancel(this.touchId);
    }
  }

  private applyCoreOutput(header: number, footer: number, state: SmartRefreshState): void {
    this.headerVisible = header > 0 || state === SmartRefreshState.Refreshing;
    this.footerVisible = footer > 0 || state === SmartRefreshState.Loading;
    animateTo({ duration: 200, curve: Curve.Friction }, () => {
      this.headerOffset = header;
      this.footerOffset = footer;
      this.refreshState = state;
    });
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // Content layer: NEVER translated (fixed mode)
      Column() {
        if (this.content != undefined) {
          this.content()
        }
      }
      .width('100%')
      .height('100%')

      // Header layer: z-top, hidden when idle, translated by offset only
      Column() {
        if (this.headerBuilder != undefined) {
          this.headerBuilder()
        } else {
          ClassicHeader()
        }
      }
      .width('100%')
      .height(this.headerHeightVp)
      .translate({ y: this.headerOffset - this.headerHeightVp })
      .visibility(this.headerVisible ? Visibility.Visible : Visibility.Hidden)
      .hitTestBehavior(HitTestMode.Transparent)

      // Footer layer: pinned to the content bottom edge, slides up
      Column() {
        Column() {
          if (this.footerBuilder != undefined) {
            this.footerBuilder()
          } else {
            ClassicFooter()
          }
        }
        .width('100%')
        .height(this.footerHeightVp)
        .translate({ y: this.footerHeightVp - this.footerOffset })
        .hitTestBehavior(HitTestMode.Transparent)
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.End)
      .visibility(this.footerVisible ? Visibility.Visible : Visibility.Hidden)
      .hitTestBehavior(HitTestMode.Transparent)

      // Transparent touch observer: topmost, keeps delivering events to
      // underlying content, feeds the gesture core
      Column()
        .width('100%')
        .height('100%')
        .hitTestBehavior(HitTestMode.Transparent)
        .onTouch((event: TouchEvent) => {
          if (event.touches.length > 0) {
            this.dispatchTouch(event.type, event.touches[0].windowX, event.touches[0].windowY);
          }
        })
    }
    .width('100%')
    .height('100%')
  }

  private progressValue(): number {
    const trigger = this.config.refreshTriggerHeight();
    if (trigger <= 0) {
      return 0;
    }
    return Math.min(this.headerOffset / trigger, 1);
  }
}

