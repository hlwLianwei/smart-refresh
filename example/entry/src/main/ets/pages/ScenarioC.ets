import { SmartRefreshLayout, SmartRefreshController } from '@lenway/smart-refresh';

interface Employee {
  name: string;
  team: string;
}

/**
 * 场景 C：SmartRefreshLayout 套普通 List（对标 activity_query_register.xml
 * 的 QueryRegisterActivity：外层刷新 + 内容列表 + 空态 + finishRefresh(noMore)）。
 *
 * 关键验证点（需求5 混用滚动不冲突）：
 * 1. 外层 SmartRefreshLayout 独占刷新手势
 * 2. 内层 List 滚动完全原生：未到顶时下拉 = 滚动列表
 * 3. 列表到顶后下拉 = 触发刷新，内容依旧不动
 * 4. onEdgeChanged 把内层边缘状态转发给外层（controller.reportEdge）
 * 5. 搜索区固定在刷新布局外，永远不下移
 * 6. 空态叠加在 Stack 上（EmptyView 同构）
 */
@Entry
@Component
struct ScenarioC {
  @State controller: SmartRefreshController = new SmartRefreshController();
  @State keyword: string = '';
  @State employees: Array<Employee> = new Array<Employee>();
  @State hasFetch: boolean = false;
  @State isRefreshing: boolean = false;

  aboutToAppear(): void {
    this.fetchData();
  }

  build() {
    Column() {
      Row() {
        Text('场景 C')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .height(56)
      .backgroundColor('#FFFFFF')

      // 搜索区：固定在刷新布局外（对标 toolbar + 搜索块）
      Row() {
        Text('🔍')
          .fontSize(14)
        Text('点击搜索（示例）')
          .fontSize(13)
          .fontColor('#B9B9B9')
          .layoutWeight(1)
          .margin({ left: 6 })
      }
      .width('100%')
      .height(40)
      .padding({ left: 14, right: 14 })
      .backgroundColor('#EEEEEE')
      .borderRadius(20)
      .margin({ left: 12, right: 12, top: 8, bottom: 4 })
      .onClick(() => {
        this.showToast('跳转搜索页（示例）');
      })

      Stack({ alignContent: Alignment.Center }) {
        SmartRefreshLayout({
          controller: this.controller,
          enableRefresh: true,
          enableLoadMore: false,
          onRefresh: () => {
            this.fetchData();
          }
        }) {
          List({ space: 0.5 }) {
            ForEach(this.employees, (emp: Employee, index: number) => {
              ListItem() {
                Row() {
                  Text(emp.name)
                    .fontSize(15)
                    .fontColor('#333333')
                  Text(emp.team)
                    .fontSize(12)
                    .fontColor('#999999')
                    .margin({ left: 12 })
                    .layoutWeight(1)
                  Text(`#${index + 1}`)
                    .fontSize(12)
                    .fontColor('#CCCCCC')
                }
                .width('100%')
                .height(56)
                .padding({ left: 16, right: 16 })
                .backgroundColor('#FFFFFF')
                .onClick(() => {
                  this.showToast(`点击了 ${emp.name}`);
                })
              }
            }, (emp: Employee) => emp.name)
          }
          .width('100%')
          .height('100%')
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.None)
          .onScrollIndex((start: number, _end: number) => {
            // 混用核心：内层列表边缘实时上报外层刷新布局
            this.controller.reportEdge(start <= 0, false);
          })
          .onReachStart(() => {
            this.controller.reportEdge(true, false);
          })
        }
        .layoutWeight(1)

        // 空态叠加（对标 EmptyView 覆盖 layoutContent）
        if (this.hasFetch && this.employees.length === 0) {
          Column() {
            Text('📭')
              .fontSize(40)
            Text('暂无数据')
              .fontSize(14)
              .fontColor('#999999')
              .margin({ top: 8 })
            Text('下拉重试')
              .fontSize(12)
              .fontColor('#4E86DE')
              .margin({ top: 4 })
          }
        }
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }

  private fetchData(): void {
    this.isRefreshing = true;
    setTimeout(() => {
      // 模拟分页结果：刷新后填充 30 条（演示列表滚动 vs 下拉切换）
      const list: Array<Employee> = new Array<Employee>();
      for (let i = 1; i <= 30; i++) {
        list.push({ name: `员工${i}`, team: i % 2 === 0 ? '一班' : '二班' } as Employee);
      }
      this.employees = list;
      this.hasFetch = true;
      this.isRefreshing = false;
      this.controller.finishRefresh(true);
      this.showToast('查询完成（内容未移动，仅 Header 参与）');
    }, 1200);
  }

  private showToast(msg: string): void {
    console.info('[ScenarioC] ' + msg);
  }
}
