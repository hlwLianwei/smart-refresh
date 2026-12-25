import { SmartRefreshLayout, SmartRefreshController } from '@lenway/smart-refresh';

/**
 * 场景 A：SmartRefreshLayout 包住 Scroll 内容块（对标 fragment_my.xml）。
 * 验证点：
 * 1. 下拉时页面元素（头像/菜单）纹丝不动，仅 Header 出现
 * 2. 内容可正常上下滚动
 * 3. 内容块数据动态变化时 UI 自动更新（模拟用户名刷新）
 * 4. 菜单点击回调直通页面函数
 */
@Entry
@Component
struct ScenarioA {
  @State controller: SmartRefreshController = new SmartRefreshController();
  @State userName: string = '演示用户';
  @State refreshCount: number = 0;
  @State menuItems: Array<string> = ['我的企业', '企业认证', '我的项目', '修改密码', '清空缓存', '帮助与反馈'];

  build() {
    Column() {
      // 顶部固定标题栏（下拉时绝不下移）
      Row() {
        Text('场景 A')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .height(56)
      .backgroundColor('#FFFFFF')

      SmartRefreshLayout({
        controller: this.controller,
        enableRefresh: true,
        enableLoadMore: false,
        onRefresh: () => {
          this.loadData();
        }
      }) {
        // 内容：整页 Scroll，内容不动式刷新的核心验证场景
        Scroll() {
          Column() {
            // 用户信息块（动态数据）
            Row() {
              Column() {
                Row() {
                  Text(this.userName)
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
                  Text(`已刷新${this.refreshCount}次`)
                    .fontSize(10)
                    .fontColor('#FFFFFF')
                    .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                    .backgroundColor('#999999')
                    .borderRadius(4)
                    .margin({ left: 8 })
                }
                Text('用户账户：demo@lenway.dev')
                  .fontSize(12)
                  .fontColor('#B9B9B9')
                  .margin({ top: 8 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              // 头像（下拉时保持不动）
              Circle({ width: 56, height: 56 })
                .fill('#4E86DE')
            }
            .width('100%')
            .padding(16)
            .backgroundColor('#4E86DE22')

            // 动态提示条（验证 @State 响应式更新）
            Text(`下拉刷新会更新用户名与计数（当前 v${this.refreshCount}）`)
              .fontSize(12)
              .fontColor('#FF8800')
              .width('100%')
              .textAlign(TextAlign.Center)
              .padding(10)
              .backgroundColor('#FFF7E6')

            // 菜单组（点击回调）
            Column() {
              ForEach(this.menuItems, (item: string, index: number) => {
                Row() {
                  Text(item)
                    .fontSize(15)
                    .fontColor('#2E2E2E')
                    .layoutWeight(1)
                  Text('')
                    .fontSize(13)
                    .fontColor('#B9B9B9')
                  Text('›')
                    .fontSize(15)
                    .fontColor('#CCCCCC')
                    .margin({ left: 8 })
                }
                .width('100%')
                .height(52)
                .padding({ left: 16, right: 16 })
                .backgroundColor('#FFFFFF')
                .border({ width: { bottom: 0.5 }, color: '#F0F0F0' })
                .onClick(() => {
                  // 自定义块元素点击 → 页面函数
                  this.onMenuClick(item, index);
                })
              }, (item: string) => item)
            }
            .margin({ top: 10 })

            // 退出登录
            Text('退出登录')
              .fontSize(15)
              .fontColor('#E64A45')
              .width('100%')
              .textAlign(TextAlign.Center)
              .height(52)
              .backgroundColor('#FFFFFF')
              .margin({ top: 10 })
              .onClick(() => {
                this.showToast('点击了退出登录');
              })

            Text('底部版权信息 · 场景A示例')
              .fontSize(11)
              .fontColor('#BBBBBB')
              .margin({ top: 24, bottom: 40 })
          }
          .width('100%')
        }
        .width('100%')
        .height('100%')
        .scrollBar(BarState.Off)
        .onScrollEdge((side: Edge) => {
          // 关键：把内容滚动边缘上报给刷新布局（混用同款机制）
          if (side === Edge.Top) {
            this.controller.reportEdge(true, false);
          } else if (side === Edge.Bottom) {
            this.controller.reportEdge(false, true);
          } else {
            this.controller.reportEdge(false, false);
          }
        })
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }

  private loadData(): void {
    // 模拟网络请求：期间内容静止，只有 Header 在刷新位置
    setTimeout(() => {
      this.refreshCount++;
      this.userName = `演示用户${this.refreshCount}`;
      this.controller.finishRefresh(true);
    }, 1500);
  }

  private onMenuClick(item: string, index: number): void {
    this.showToast(`点击了「${item}」(index=${index})`);
  }

  private showToast(msg: string): void {
    console.info('[ScenarioA] ' + msg);
  }
}
