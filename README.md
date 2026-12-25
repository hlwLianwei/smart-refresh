# @lenway/smart-refresh

SmartRefreshLayout and RecyclerView components for HarmonyOS ArkUI (ArkTS).

Ported from Android [SmartRefreshLayout](https://github.com/scwang90/SmartRefreshLayout)
and androidx RecyclerView usage patterns, redesigned for ArkUI:

- **Fixed-content refresh**: page content never moves while pulling — only the
  header/footer translates (SmartRefreshLayout "fixed" mode).
- **Zero gesture conflict**: the components register no gesture recognizers.
  Inner `Scroll` / `List` / `Grid` / `WaterFlow` keep native scrolling.
  Horizontal swipes (Tabs/Swiper) and diagonal gestures pass through via
  axis-lock.
- **Mixed or standalone**: use `SmartRefreshLayout` around any content, use
  `RecyclerView` alone with its built-in refresh kernel, or nest
  `RecyclerView` inside `SmartRefreshLayout` (outer layout owns gestures).

## Download & Install

```
ohpm install @lenway/smart-refresh
```

Or in `oh-package.json5`:

```
"dependencies": {
  "@lenway/smart-refresh": "^1.0.0"
}
```

## Required permissions

None.

## Constraints

- API 12 (OpenHarmony 5.0) or later
- ArkTS stage model, ArkUI declarative UI
- Phone / tablet / 2in1

## Usage

### 1. SmartRefreshLayout around arbitrary content

```ets
import { SmartRefreshLayout, SmartRefreshController } from '@lenway/smart-refresh';

@Entry
@Component
struct DemoPage {
  @State controller: SmartRefreshController = new SmartRefreshController();

  build() {
    Column() {
      // TitleBar or any fixed top area stays outside
      SmartRefreshLayout({
        controller: this.controller,
        enableRefresh: true,
        enableLoadMore: true,
        onRefresh: () => {
          // load data ...
          this.controller.finishRefresh(true);
        },
        onLoadMore: () => {
          // load more ...
          this.controller.finishLoadMore(true);
        }
      }) {
        Scroll() {
          Column() {
            // your content, never moves during refresh
          }
        }
      }
      .layoutWeight(1)
    }
  }
}
```

Note: the host page must report scroll edges so pulling starts only at the
top/bottom edge. Use the built-in observer layer (automatic) or call
`reportEdge` from your own `Scroller` callbacks for precise control.

### 2. RecyclerView standalone with built-in refresh + load more

```ets
import { RecyclerView, SmartRefreshController } from '@lenway/smart-refresh';

@Component
struct DemoList {
  @State controller: SmartRefreshController = new SmartRefreshController();
  @State items: Array<string> = ['a', 'b', 'c'];

  build() {
    RecyclerView({
      controller: this.controller,
      items: this.items,
      enableRefresh: true,
      enableLoadMore: true,
      itemLayout: (item: string, index: number) => {
        Text(`${index + 1}. ${item}`).fontSize(14).padding(12)
      },
      onRefresh: () => {
        this.controller.finishRefresh(true);
      },
      onLoadMore: () => {
        this.controller.finishLoadMore(true);
      },
      onItemClick: (item: string, index: number) => {
        // straight to your handler
      }
    })
  }
}
```

### 3. RecyclerView with adapter + granular notify

```ets
import { RecyclerView, SimpleAdapter, SmartRefreshController } from '@lenway/smart-refresh';

@Component
struct DemoAdapter {
  @State controller: SmartRefreshController = new SmartRefreshController();
  adapter: SimpleAdapter<string> = new SimpleAdapter<string>();

  build() {
    RecyclerView({
      controller: this.controller,
      adapter: this.adapter,
      layoutManager: LayoutMode.Grid,
      spanCount: 2,
      itemDecoration: { space: 8 },
      itemLayout: (item: string, index: number) => {
        Text(item).fontSize(14)
      }
    })
  }

  load(list: Array<string>) {
    this.adapter.setData(list);          // notifyDataSetChanged
    this.adapter.append(more);           // notifyItemRangeInserted
  }
}
```

### 4. Mixed use (outer refresh, inner list)

```ets
SmartRefreshLayout({ controller: c, onRefresh: ... }) {
  Column() {
    SearchBarLikeHeader()                  // header block outside the list
    RecyclerView({
      controller: innerController,         // separate controller
      items: this.items,
      enableRefresh: false,                // inner refresh disabled
      enableLoadMore: false,
      itemLayout: ...
    })
    .layoutWeight(1)
  }
}
```

## API overview

### SmartRefreshLayout

| Parameter | Type | Default | Description |
|---|---|---|---|
| controller | SmartRefreshController | required | programmatic control |
| enableRefresh | boolean | true | pull-to-refresh switch |
| enableLoadMore | boolean | false | load-more switch |
| headerBuilder / footerBuilder | CustomBuilder | Classic views | custom header/footer |
| headerMaxDragRate / footerMaxDragRate | number | 2.0 | max drag = rate × height |
| maxDrag | number | 0 | absolute max drag override |
| refreshTriggerRate / loadMoreTriggerRate | number | 0.85 | release trigger ratio |
| dragDamping | number | 1.0 | drag damping |
| headerHeightVp / footerHeightVp | number | 60 | header/footer height (vp) |
| autoRefresh / autoLoadMore | boolean | false | trigger automatically |

### SmartRefreshController

`finishRefresh(success?, delay?)`, `finishLoadMore(success?, delay?)`,
`autoRefresh(duration?)`, `autoLoadMore(duration?)`,
`setNoMoreData(bool)`, `resetNoMoreData()`,
`setEnableRefresh(bool)`, `setEnableLoadMore(bool)`.

### RecyclerView

| Parameter | Type | Default | Description |
|---|---|---|---|
| items | Array | [] | plain-array data mode |
| adapter | RecyclerViewAdapter | null | adapter mode with granular notify |
| layoutManager | LayoutMode | Linear | Linear / Grid / StaggeredGrid |
| orientation | Orientation | Vertical | scroll axis |
| spanCount | number | 1 | columns for grid modes |
| itemDecoration | ItemDecoration | null | divider / spacing |
| enableRefresh / enableLoadMore | boolean | false | built-in refresh kernel |
| itemLayout | (item, index) => void | — | item renderer |
| headerLayout / footerLayout / emptyLayout | () => void | — | slot renderers |
| onItemClick / onItemLongClick | callback | — | host handlers |
| scroller | Scroller | new | scroll control passthrough |

## Directory structure

```
smart-refresh/
├─ Index.ets                          # public entry
├─ smart-refresh/
│  ├─ src/main/ets/
│  │  ├─ core/                       # gesture state machine
│  │  ├─ components/                 # SmartRefreshLayout, RecyclerView
│  │  ├─ model/                      # adapter, data source
│  │  └─ view/                       # ClassicHeader, ClassicFooter
│  └─ src/main/module.json5
├─ example/                          # demo project
├─ LICENSE                           # Apache-2.0
├─ CHANGELOG.md
└─ README.md
```

## Contributing

Issues and pull requests are welcome at the repository page.

## License

[Apache-2.0](./LICENSE)
