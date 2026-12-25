import { RecyclerView, SmartRefreshController, ItemRenderParam } from '@lenway/smart-refresh';

interface DemoRecord {
  id: number;
  name: string;
  time: string;
  direction: string;
}

/**
 * 场景 B：RecyclerView 单独使用（对标考勤列表页 GjtAttendanceRecordPage）。
 * 验证点：
 * 1. 下拉刷新 + 上拉加载在同一组件内完成
 * 2. items 数组变化驱动 UI 动态更新
 * 3. item 点击/长按回调
 * 4. setNoMoreData 后 Footer 显示"没有更多"
 * 5. 头部/尾部自定义块
 */
// 全局 @Builder（wrapBuilder 约束：不能访问组件 this，纯函数渲染）
@Builder
function recordItem(p: ItemRenderParam) {
  Row() {
    Text((p.item as DemoRecord).name)
      .fontSize(14)
      .fontColor('#333333')
      .layoutWeight(1)
    Column() {
      Text((p.item as DemoRecord).time)
        .fontSize(12)
        .fontColor('#666666')
      Text((p.item as DemoRecord).direction)
        .fontSize(12)
        .fontColor((p.item as DemoRecord).direction === '入场' ? '#50D300' : '#F00067')
    }
    .alignItems(HorizontalAlign.End)
    .margin({ left: 12 })
    Text('›')
      .fontSize(14)
      .fontColor('#CCCCCC')
      .margin({ left: 12 })
  }
  .width('100%')
  .height(58)
  .padding({ left: 16, right: 16 })
  .backgroundColor('#FFFFFF')
}

@Entry
@Component
struct ScenarioB {
  @State controller: SmartRefreshController = new SmartRefreshController();
  @State items: Array<DemoRecord> = new Array<DemoRecord>();
  @State page: number = 1;
  @State noMore: boolean = false;
  private seq: number = 0;

  aboutToAppear(): void {
    this.items = this.makePage(1);
  }

  build() {
    Column() {
      Row() {
        Text('场景 B')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .height(56)
      .backgroundColor('#FFFFFF')

      RecyclerView({
        controller: this.controller,
        items: this.items,
        enableRefresh: true,
        enableLoadMore: true,
        layoutManager: LayoutMode.Linear,
        itemDecoration: { strokeWidth: 0.5, color: '#E9E9E9' },
        itemBuilder: wrapBuilder(recordItem),
        onItemClick: (item: object, index: number) => {
          this.showToast(`点击了 ${index + 1}. ${(item as DemoRecord).name}`);
        },
        onItemLongClick: (item: object, index: number) => {
          this.showToast(`长按了 ${index + 1}. ${(item as DemoRecord).name}`);
        },
        onRefresh: () => {
          this.refresh();
        },
        onLoadMore: () => {
          this.loadMore();
        }
      })
        .layoutWeight(1)
        .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }

  private makePage(page: number): Array<DemoRecord> {
    const list: Array<DemoRecord> = new Array<DemoRecord>();
    for (let i = 0; i < 15; i++) {
      this.seq++;
      list.push({
        id: this.seq,
        name: `工人${this.seq}`,
        time: `08:${(i * 3 % 60).toString().padStart(2, '0')}:12`,
        direction: i % 2 === 0 ? '入场' : '出场'
      } as DemoRecord);
    }
    return page === 1 ? list : list;
  }

  private refresh(): void {
    setTimeout(() => {
      this.seq = 0;
      this.page = 1;
      this.noMore = false;
      this.controller.resetNoMoreData();
      this.items = this.makePage(1);
      this.controller.finishRefresh(true);
      this.showToast(`刷新完成，共${this.items.length}条`);
    }, 1200);
  }

  private loadMore(): void {
    setTimeout(() => {
      this.page++;
      const more: Array<DemoRecord> = this.makePage(this.page);
      if (this.page >= 3) {
        // 第3页后没有更多：Footer 转"没有更多"态
        this.controller.setNoMoreData(true);
        this.controller.finishLoadMore(true);
        this.showToast('没有更多数据了');
        return;
      }
      this.items = this.items.concat(more);
      this.controller.finishLoadMore(true);
      this.showToast(`加载${more.length}条，共${this.items.length}条`);
    }, 1200);
  }

  private showToast(msg: string): void {
    console.info('[ScenarioB] ' + msg);
  }
}
