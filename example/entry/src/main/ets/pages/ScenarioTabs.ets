import { RecyclerView, SmartRefreshController, ItemRenderParam } from '@lenway/smart-refresh';

interface TabItem {
  title: string;
  value: number;
}

/**
 * 压力场景：Tabs（横滑）内嵌 RecyclerView 内建刷新（对标 MyFragment 所在主页）。
 * 验证点（需求5 纵向/横向/斜向）：
 * 1. Tab 间横滑：任何位置横滑都正常切页，绝不下拉
 * 2. 列表到顶下拉：触发刷新，不影响横滑
 * 3. 斜向滑动：按首次过阈值的主轴锁定，杜绝"既滚又刷"
 * 4. 内容刷新时 UI 静止
 */
// 全局 item builder（wrapBuilder 约束）
@Builder
function tabItem(p: ItemRenderParam) {
  Row() {
    Text((p.item as TabItem).title)
      .fontSize(14)
      .fontColor('#333333')
      .layoutWeight(1)
    Text(`${(p.item as TabItem).value}`)
      .fontSize(13)
      .fontColor('#4E86DE')
  }
  .width('100%')
  .height(52)
  .padding({ left: 16, right: 16 })
  .backgroundColor('#FFFFFF')
}

@Entry
@Component
struct ScenarioTabs {
  @State controllerA: SmartRefreshController = new SmartRefreshController();
  @State controllerB: SmartRefreshController = new SmartRefreshController();
  @State itemsA: Array<TabItem> = new Array<TabItem>();
  @State itemsB: Array<TabItem> = new Array<TabItem>();
  @State refreshLog: string = '刷新日志：';

  aboutToAppear(): void {
    this.itemsA = this.makeItems('A');
    this.itemsB = this.makeItems('B');
  }

  build() {
    Column() {
      Row() {
        Text('压力：Tabs + 刷新')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .height(56)
      .backgroundColor('#FFFFFF')

      // 刷新日志（验证刷新触发与内容静止）
      Text(this.refreshLog)
        .fontSize(11)
        .fontColor('#FF8800')
        .width('100%')
        .textAlign(TextAlign.Center)
        .padding(6)
        .backgroundColor('#FFF7E6')

      Tabs({ barPosition: BarPosition.Start }) {
        TabContent() {
          this.buildTab(this.itemsA, this.controllerA, 'A')
        }
        .tabBar('列表 A')

        TabContent() {
          this.buildTab(this.itemsB, this.controllerB, 'B')
        }
        .tabBar('列表 B')

        TabContent() {
          Column() {
            Text('第三个 Tab')
              .fontSize(15)
              .fontColor('#666666')
            Text('用于验证横滑越过本页时列表手势不受干扰')
              .fontSize(12)
              .fontColor('#999999')
              .margin({ top: 8 })
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
        }
        .tabBar('其他')
      }
      .layoutWeight(1)
      .barMode(BarMode.Fixed)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }

  @Builder
  buildTab(items: Array<TabItem>, controller: SmartRefreshController, tag: string) {
    RecyclerView({
      controller: controller,
      items: items,
      enableRefresh: true,
      enableLoadMore: false,
      itemBuilder: wrapBuilder(tabItem),
      onRefresh: () => {
        this.doRefresh(controller, tag);
      }
    })
      .width('100%')
      .height('100%')
  }

  private makeItems(tag: string): Array<TabItem> {
    const list: Array<TabItem> = new Array<TabItem>();
    for (let i = 1; i <= 20; i++) {
      list.push({ title: `${tag}项 ${i}`, value: i * 10 } as TabItem);
    }
    return list;
  }

  private doRefresh(controller: SmartRefreshController, tag: string): void {
    this.refreshLog = `刷新日志：${tag} 列表刷新中…（横滑试试）`;
    setTimeout(() => {
      this.refreshLog = `刷新日志：${tag} 刷新完成`;
      controller.finishRefresh(true);
    }, 1200);
  }
}
