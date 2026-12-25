# @lenway/smart-refresh

适用于 HarmonyOS ArkUI（ArkTS）的 SmartRefreshLayout 与 RecyclerView 组件。

移植自 Android [SmartRefreshLayout](https://github.com/scwang90/SmartRefreshLayout)
与 androidx RecyclerView 的使用模式，并针对 ArkUI 重新设计：

- **固定式内容刷新**：下拉过程中页面内容纹丝不动——仅头/尾视图平移
  （对标 SmartRefreshLayout 的 "fixed" 模式）。
- **零手势冲突**：组件不注册任何手势识别器。内部 `Scroll` / `List` /
  `Grid` / `WaterFlow` 保持原生滚动；横向滑动（Tabs/Swiper）与斜向手势
  通过轴锁定机制穿透。
- **混合或独立使用**：`SmartRefreshLayout` 可包裹任意内容；`RecyclerView`
  可单独使用（内建刷新内核）；也可将 `RecyclerView` 嵌套在
  `SmartRefreshLayout` 内（由外层接管手势）。

## 下载安装

```
ohpm install @lenway/smart-refresh
```

或在 `oh-package.json5` 中添加：

```
"dependencies": {
  "@lenway/smart-refresh": "^1.0.0"
}
```

## 所需权限

无。

## 使用约束

- API 12（OpenHarmony 5.0）及以上
- ArkTS Stage 模型，ArkUI 声明式 UI
- 手机 / 平板 / 2in1

## 使用示例

### 1. SmartRefreshLayout 包裹任意内容

```ets
import { SmartRefreshLayout, SmartRefreshController } from '@lenway/smart-refresh';

@Entry
@Component
struct DemoPage {
  @State controller: SmartRefreshController = new SmartRefreshController();

  build() {
    Column() {
      // 标题栏或任意固定顶部区域放在外面
      SmartRefreshLayout({
        controller: this.controller,
        enableRefresh: true,
        enableLoadMore: true,
        onRefresh: () => {
          // 加载数据 ...
          this.controller.finishRefresh(true);
        },
        onLoadMore: () => {
          // 加载更多 ...
          this.controller.finishLoadMore(true);
        }
      }) {
        Scroll() {
          Column() {
            // 你的内容，刷新过程中不会移动
          }
        }
      }
      .layoutWeight(1)
    }
  }
}
```

说明：宿主页面需上报滚动边缘状态，才能保证只在顶部/底部边缘触发下拉/上拉。
可使用内建观察层（自动生效），也可在自己的 `Scroller` 回调中调用
`reportEdge` 实现精确控制。

### 2. RecyclerView 独立使用（内建下拉刷新 + 上拉加载）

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
        // 直接回调到宿主处理函数
      }
    })
  }
}
```

### 3. RecyclerView + 适配器模式（细粒度 notify）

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

### 4. 混合使用（外层刷新，内层列表）

```ets
SmartRefreshLayout({ controller: c, onRefresh: ... }) {
  Column() {
    SearchBarLikeHeader()                  // 列表外的头部块
    RecyclerView({
      controller: innerController,         // 独立控制器
      items: this.items,
      enableRefresh: false,                // 关闭内层刷新
      enableLoadMore: false,
      itemLayout: ...
    })
    .layoutWeight(1)
  }
}
```

## API 概览

### SmartRefreshLayout

| 参数 | 类型 | 默认值 | 说明 |
|---|---|---|---|
| controller | SmartRefreshController | 必填 | 编程式控制 |
| enableRefresh | boolean | true | 下拉刷新开关 |
| enableLoadMore | boolean | false | 上拉加载开关 |
| headerBuilder / footerBuilder | CustomBuilder | 经典视图 | 自定义头/尾 |
| headerMaxDragRate / footerMaxDragRate | number | 2.0 | 最大拖拽 = 比率 × 高度 |
| maxDrag | number | 0 | 绝对最大拖拽覆盖 |
| refreshTriggerRate / loadMoreTriggerRate | number | 0.85 | 释放触发比例 |
| dragDamping | number | 1.0 | 拖拽阻尼 |
| headerHeightVp / footerHeightVp | number | 60 | 头/尾高度（vp） |
| autoRefresh / autoLoadMore | boolean | false | 自动触发 |

### SmartRefreshController

`finishRefresh(success?, delay?)`、`finishLoadMore(success?, delay?)`、
`autoRefresh(duration?)`、`autoLoadMore(duration?)`、
`setNoMoreData(bool)`、`resetNoMoreData()`、
`setEnableRefresh(bool)`、`setEnableLoadMore(bool)`、
`reportEdge(atTop, atBottom)`（混合使用时由宿主上报边缘状态）。

### RecyclerView

| 参数 | 类型 | 默认值 | 说明 |
|---|---|---|---|
| items | Array | [] | 纯数组数据模式 |
| adapter | RecyclerViewAdapter | null | 适配器模式（细粒度 notify） |
| layoutManager | LayoutMode | Linear | 线性 / 网格 / 瀑布流 |
| orientation | Orientation | Vertical | 滚动轴向 |
| spanCount | number | 1 | 网格列数 |
| itemDecoration | ItemDecoration | null | 分割线 / 间距 |
| enableRefresh / enableLoadMore | boolean | false | 内建刷新内核 |
| itemLayout | (item, index) => void | — | 条目渲染器 |
| headerLayout / footerLayout / emptyLayout | () => void | — | 头/尾/空态插槽渲染器 |
| onEdgeChanged | callback | — | 边缘变化回调（混合使用时转发给外层） |
| onItemClick / onItemLongClick | callback | — | 宿主点击处理 |
| scroller | Scroller | new | 滚动控制透传 |

## 目录结构

```
smart-refresh/
├─ Index.ets                          # 公开入口
├─ smart-refresh/
│  ├─ src/main/ets/
│  │  ├─ core/                       # 手势状态机
│  │  ├─ components/                 # SmartRefreshLayout、RecyclerView
│  │  ├─ model/                      # 适配器、数据源
│  │  └─ view/                       # ClassicHeader、ClassicFooter
│  └─ src/main/module.json5
├─ example/                          # 示例工程（三场景 Demo）
├─ LICENSE                           # Apache-2.0
├─ CHANGELOG.md
└─ README.md
```

## 参与贡献

欢迎前往仓库页面提交 Issue 与 Pull Request。

## 开源许可

[Apache-2.0](./LICENSE)
