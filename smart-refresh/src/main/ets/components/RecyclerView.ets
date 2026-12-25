import { RecyclerViewAdapter } from '../model/RecyclerViewAdapter';
import { DataChange } from '../model/RecyclerViewAdapter';
import { AdapterDataSource } from '../model/AdapterDataSource';
import { SmartRefreshController } from '../core/SmartRefreshController';
import { SmartRefreshConfig, ScrollEdgeState } from '../core/SmartRefreshConfig';
import { SmartRefreshCore } from '../core/SmartRefreshCore';
import { SmartRefreshState } from '../core/SmartRefreshState';
import { ClassicHeader } from '../view/ClassicHeader';
import { ClassicFooter } from '../view/ClassicFooter';

/**
 * LayoutManager modes, aligned with LinearLayoutManager / GridLayoutManager /
 * StaggeredGridLayoutManager.
 */
export enum LayoutMode {
  Linear = 0,
  Grid = 1,
  StaggeredGrid = 2
}

/**
 * ItemDecoration flavor: divider line for linear, spacing for grids.
 */
export interface ItemDecoration {
  strokeWidth?: number;
  color?: ResourceColor;
  startMargin?: number;
  endMargin?: number;
  /** spacing between items (list rows or grid/staggered columns) */
  space?: number;
}

/**
 * Render parameter passed to the page-level item builder.
 * Pages declare a global @Builder and pass wrapBuilder(myItemBuilder):
 *
 * @Builder function myItem(p: ItemRenderParam) {
 *   Text((p.item as MyData).name)
 * }
 *
 * Click / long-click are attached by RecyclerView itself, so the global
 * builder never needs page state.
 */
export interface ItemRenderParam {
  item: object;
  index: number;
}

/**
 * RecyclerView for ArkUI.
 *
 * Ported from androidx RecyclerView + common adapter patterns:
 * - two data modes:
 *   A) items: plain array (ForEach render)
 *   B) adapter: RecyclerViewAdapter with granular notifyXXX + LazyForEach
 * - layoutManager: linear / grid / staggeredGrid + spanCount
 * - itemDecoration: divider / spacing
 * - header / footer / empty slots (@BuilderParam)
 * - item click / long click straight to host callbacks
 * - optional built-in refresh kernel (SmartRefreshLayout gesture core):
 *   enableRefresh / enableLoadMore turn this single component into a
 *   pull-to-refresh + load-more list (standalone scenario)
 *
 * Mixed use: embed inside SmartRefreshLayout with both switches false,
 * outer layout owns refresh gestures, zero event overlap.
 */
@Component
export struct RecyclerView {
  // ---------- data mode A: plain array ----------
  @Prop @Watch('onItemsChanged') items: Array<object> = new Array<object>();

  // ---------- data mode B: adapter (reference, non-reactive by design) ----------
  adapter: RecyclerViewAdapter<object> | null = null;

  // ---------- layout manager ----------
  layoutManager: LayoutMode = LayoutMode.Linear;
  spanCount: number = 1;
  itemDecoration: ItemDecoration | null = null;

  // ---------- item renderer: wrapBuilder(pageItemBuilder) ----------
  itemBuilder: WrappedBuilder<[ItemRenderParam]> | null = null;

  // ---------- slots (arrow functions with page state closure) ----------
  @BuilderParam headerBuilder?: () => void;
  @BuilderParam footerBuilder?: () => void;
  @BuilderParam emptyBuilder?: () => void;

  // ---------- built-in refresh kernel ----------
  @Prop @Watch('onSwitchChanged') enableRefresh: boolean = false;
  @Prop @Watch('onSwitchChanged') enableLoadMore: boolean = false;
  /** Reference-passed controller (built-in refresh) */
  @Link controller: SmartRefreshController;

  // ---------- host callbacks ----------
  onItemClick: (item: object, index: number) => void = (_item: object, _index: number) => {};
  onItemLongClick: (item: object, index: number) => void = (_item: object, _index: number) => {};
  onRefresh: () => void = () => {};
  onLoadMore: () => void = () => {};
  /**
   * Edge change callback: forward into SmartRefreshController.reportEdge()
   * when embedded in a SmartRefreshLayout (mixed use scenario), so the outer
   * layout knows when the inner list is at top/bottom.
   */
  onEdgeChanged: (atTop: boolean, atBottom: boolean) => void =
    (_atTop: boolean, _atBottom: boolean) => {};
  /** Scroller passthrough for host scroll control */
  scroller: Scroller = new Scroller();

  // ---------- internal state ----------
  @State private adapterSource: AdapterDataSource<object> = new AdapterDataSource<object>();
  @State private isEmpty: boolean = false;
  @State private headerOffset: number = 0;
  @State private footerOffset: number = 0;
  @State private refreshState: SmartRefreshState = SmartRefreshState.None;
  @State private headerVisible: boolean = false;
  @State private footerVisible: boolean = false;

  private config: SmartRefreshConfig = new SmartRefreshConfig();
  private edge: ScrollEdgeState = new ScrollEdgeState();
  private core: SmartRefreshCore | null = null;
  private touchId: number = 0;
  /** scroll lifecycle flags for accurate top-edge detection */
  private isListScrolling: boolean = false;
  private listStartIndex: number = 0;
  private dataListener: (change: DataChange) => void = (_change: DataChange) => {
    this.updateEmpty();
  };

  aboutToAppear(): void {
    if (this.adapter != null) {
      this.adapterSource.attach(this.adapter);
      this.adapter.registerDataListener(this.dataListener);
    }
    this.updateEmpty();

    this.config.headerHeight = 60;
    this.config.footerHeight = 60;
    this.core = new SmartRefreshCore(this.config, this.edge);
    this.core.enableRefresh = this.enableRefresh;
    this.core.enableLoadMore = this.enableLoadMore;
    this.core.onOffsetChanged = (header: number, footer: number, state: SmartRefreshState) => {
      this.applyCoreOutput(header, footer, state);
    };
    this.core.onRefresh = () => {
      this.onRefresh();
    };
    this.core.onLoadMore = () => {
      this.onLoadMore();
    };

    this.controller.stateHandler = (state: SmartRefreshState, _m: number, _s: boolean) => {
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

  aboutToDisappear(): void {
    if (this.adapter != null) {
      this.adapter.unregisterDataListener(this.dataListener);
    }
    this.adapterSource.detach();
  }

  onItemsChanged(): void {
    this.updateEmpty();
  }

  onSwitchChanged(): void {
    if (this.core != null) {
      this.core.enableRefresh = this.enableRefresh;
      this.core.enableLoadMore = this.enableLoadMore;
    }
  }

  private hasAdapter(): boolean {
    return this.adapter != null;
  }

  private itemCount(): number {
    return this.hasAdapter() ? this.adapterSource.totalCount() : this.items.length;
  }

  private updateEmpty(): void {
    this.isEmpty = this.itemCount() === 0;
  }

  /** Edge reporting for built-in gesture core + host notification */
  reportEdge(atTop: boolean, atBottom: boolean): void {
    const changed: boolean = this.edge.atTop !== atTop || this.edge.atBottom !== atBottom;
    this.edge.update(atTop, atBottom);
    if (changed) {
      this.onEdgeChanged(atTop, atBottom);
    }
  }

  /** Touch pipeline feeding built-in gesture core */
  dispatchTouch(type: number, x: number, y: number): void {
    if (this.core == null) {
      return;
    }
    if (type === 0) {
      this.touchId++;
      this.core.onTouchDown(x, y, this.touchId);
    } else if (type === 1) {
      this.core.onTouchMove(x, y, this.touchId);
    } else if (type === 2) {
      this.core.onTouchUp(this.touchId);
    } else if (type === 3) {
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
      // Body: empty view or scrollable
      Column() {
        if (this.isEmpty) {
          if (this.emptyBuilder != undefined) {
            this.emptyBuilder()
          } else {
            this.defaultEmpty()
          }
        } else {
          this.buildBody()
        }
      }
      .width('100%')
      .height('100%')

      // Built-in header layer
      if (this.enableRefresh) {
        Column() {
          if (this.headerBuilder != undefined) {
            this.headerBuilder()
          }
        }
        .width('100%')
        .height(60)
        .translate({ y: this.headerOffset - 60 })
        .visibility(this.headerVisible ? Visibility.Visible : Visibility.Hidden)
        .hitTestBehavior(HitTestMode.Transparent)
      }

      // Built-in footer layer
      if (this.enableLoadMore) {
        Column() {
          Column() {
            if (this.footerBuilder != undefined) {
              this.footerBuilder()
            }
          }
          .width('100%')
          .height(60)
          .translate({ y: 60 - this.footerOffset })
          .hitTestBehavior(HitTestMode.Transparent)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.End)
        .visibility(this.footerVisible ? Visibility.Visible : Visibility.Hidden)
        .hitTestBehavior(HitTestMode.Transparent)
      }

      // Touch observer feeding built-in gesture core
      if (this.enableRefresh || this.enableLoadMore) {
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
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  private buildBody() {
    if (this.layoutManager === LayoutMode.Linear) {
      this.buildList()
    } else if (this.layoutManager === LayoutMode.Grid) {
      this.buildGrid()
    } else {
      this.buildWaterFlow()
    }
  }

  private makeParam(item: object, index: number): ItemRenderParam {
    const p: ItemRenderParam = { item: item, index: index };
    return p;
  }

  @Builder
  private ItemRow(item: object, index: number) {
    Column() {
      if (this.itemBuilder != null) {
        this.itemBuilder.builder(this.makeParam(item, index))
      } else {
        Text(`#${index}`).fontSize(14)
      }
    }
    .width('100%')
    .onClick(() => {
      this.onItemClick(item, index);
    })
    .gesture(LongPressGesture()
      .onAction(() => {
        this.onItemLongClick(item, index);
      }))
  }

  @Builder
  private buildList() {
    List({ scroller: this.scroller, space: this.decorationSpace() }) {
      ListItem() {
        if (this.headerBuilder != undefined) {
          this.headerBuilder()
        }
      }
      if (this.hasAdapter()) {
        LazyForEach(this.adapterSource, (item: object, index: number) => {
          ListItem() {
            this.ItemRow(item, index)
          }
        }, (_item: object, index: number) => `idx_${index}`)
      } else {
        ForEach(this.items, (item: object, index: number) => {
          ListItem() {
            this.ItemRow(item, index)
          }
        }, (_item: object, index: number) => `idx_${index}`)
      }
      ListItem() {
        if (this.footerBuilder != undefined) {
          this.footerBuilder()
        }
      }
    }
    .layoutWeight(1)
    .width('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .divider(this.linearDivider())
    .edgeEffect(EdgeEffect.None)
    .onScrollIndex((start: number, _end: number, _center: number) => {
      if (start <= 0 && !this.isListScrolling) {
        this.reportEdge(true, false);
      } else if (this.isListScrolling) {
        this.reportEdge(false, this.edge.atBottom);
      }
    })
    .onReachStart(() => {
      this.isListScrolling = false;
      this.reportEdge(true, this.edge.atBottom);
    })
    .onScrollStart(() => {
      this.isListScrolling = true;
    })
    .onScrollStop(() => {
      this.isListScrolling = false;
      this.reportEdge(this.listStartIndex <= 0, this.edge.atBottom);
    })
    .onReachEnd(() => {
      this.reportEdge(this.edge.atTop, true);
    })
  }

  @Builder
  private buildGrid() {
    Grid() {
      GridItem() {
        if (this.headerBuilder != undefined) {
          this.headerBuilder()
        }
      }
      if (this.hasAdapter()) {
        LazyForEach(this.adapterSource, (item: object, index: number) => {
          GridItem() {
            this.ItemRow(item, index)
          }
        }, (_item: object, index: number) => `idx_${index}`)
      } else {
        ForEach(this.items, (item: object, index: number) => {
          GridItem() {
            this.ItemRow(item, index)
          }
        }, (_item: object, index: number) => `idx_${index}`)
      }
      GridItem() {
        if (this.footerBuilder != undefined) {
          this.footerBuilder()
        }
      }
    }
    .layoutWeight(1)
    .width('100%')
    .columnsTemplate(this.gridColumns())
    .columnsGap(this.decorationSpace())
    .rowsGap(this.decorationSpace())
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.None)
    .onScrollIndex((start: number, _end: number) => {
      this.listStartIndex = start;
      if (start <= 0 && !this.isListScrolling) {
        this.reportEdge(true, false);
      } else if (this.isListScrolling) {
        this.reportEdge(false, this.edge.atBottom);
      }
    })
    .onReachStart(() => {
      this.isListScrolling = false;
      this.reportEdge(true, this.edge.atBottom);
    })
    .onScrollStart(() => {
      this.isListScrolling = true;
    })
    .onScrollStop(() => {
      this.isListScrolling = false;
      this.reportEdge(this.listStartIndex <= 0, this.edge.atBottom);
    })
    .onReachEnd(() => {
      this.reportEdge(this.edge.atTop, true);
    })
  }

  @Builder
  private buildWaterFlow() {
    WaterFlow() {
      FlowItem() {
        if (this.headerBuilder != undefined) {
          this.headerBuilder()
        }
      }
      if (this.hasAdapter()) {
        LazyForEach(this.adapterSource, (item: object, index: number) => {
          FlowItem() {
            this.ItemRow(item, index)
          }
        }, (_item: object, index: number) => `idx_${index}`)
      } else {
        ForEach(this.items, (item: object, index: number) => {
          FlowItem() {
            this.ItemRow(item, index)
          }
        }, (_item: object, index: number) => `idx_${index}`)
      }
      FlowItem() {
        if (this.footerBuilder != undefined) {
          this.footerBuilder()
        }
      }
    }
    .layoutWeight(1)
    .width('100%')
    .columnsTemplate(this.gridColumns())
    .columnsGap(this.decorationSpace())
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.None)
    .onScrollIndex((start: number, _end: number) => {
      this.listStartIndex = start;
      if (start <= 0 && !this.isListScrolling) {
        this.reportEdge(true, false);
      } else if (this.isListScrolling) {
        this.reportEdge(false, this.edge.atBottom);
      }
    })
    .onReachStart(() => {
      this.isListScrolling = false;
      this.reportEdge(true, this.edge.atBottom);
    })
    .onScrollStart(() => {
      this.isListScrolling = true;
    })
    .onScrollStop(() => {
      this.isListScrolling = false;
      this.reportEdge(this.listStartIndex <= 0, this.edge.atBottom);
    })
    .onReachEnd(() => {
      this.reportEdge(this.edge.atTop, true);
    })
  }

  private decorationSpace(): number {
    if (this.itemDecoration != null && this.itemDecoration.space != undefined) {
      return this.itemDecoration.space;
    }
    return 0;
  }

  private gridColumns(): string {
    const n: number = Math.max(this.spanCount, 1);
    return `repeat(${n}, 1fr)`;
  }

  private linearDivider(): ListDividerOptions | undefined {
    const d = this.itemDecoration;
    if (d == null || d.strokeWidth == undefined) {
      return undefined;
    }
    return {
      strokeWidth: d.strokeWidth,
      color: d.color ?? '#E9E9E9',
      startMargin: d.startMargin ?? 0,
      endMargin: d.endMargin ?? 0
    };
  }

  @Builder
  private defaultEmpty() {
    Column() {
      Text('暂无数据')
        .fontSize(14)
        .fontColor('#999999')
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
