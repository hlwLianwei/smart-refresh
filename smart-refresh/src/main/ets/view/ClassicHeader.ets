import { SmartRefreshState } from '../core/SmartRefreshState';

/**
 * Classic style refresh header, SmartRefreshLayout ClassicsHeader flavor.
 * - Pulling: shows arrow + text driven by drag progress
 * - Over trigger: "Release to refresh"
 * - Refreshing: rotating loading indicator + "Refreshing"
 * - Finished: "Refresh complete"
 *
 * Custom state text can be provided per state; empty strings keep defaults.
 */
@Component
export struct ClassicHeader {
  /** Current machine state */
  @Prop state: SmartRefreshState = SmartRefreshState.None;
  /** Drag progress 0..1 relative to trigger height */
  @Prop progress: number = 0;
  /** Optional custom texts */
  @Prop pullingText: string = '';
  @Prop releaseText: string = '';
  @Prop refreshingText: string = '';
  @Prop finishText: string = '';
  /** Indicator color */
  @Prop indicatorColor: string = '#888888';
  /** Text color */
  @Prop textColor: string = '#666666';

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Row() {
        // Indicator zone
        Stack({ alignContent: Alignment.Center }) {
          LoadingProgress()
            .width(24)
            .height(24)
            .color(this.indicatorColor)
            .opacity(this.isRefreshing() ? 1 : 0)
          Text(this.isOverTrigger() ? '↓' : '↑')
            .fontSize(16)
            .fontColor(this.indicatorColor)
            .rotate({ angle: this.isOverTrigger() ? 180 : 0 })
            .opacity(this.isRefreshing() ? 0 : 1)
        }
        .width(28)
        .height(28)

        Text(this.statusText())
          .fontSize(13)
          .fontColor(this.textColor)
          .margin({ left: 8 })
      }
    }
    .width('100%')
    .height('100%')
  }

  private isRefreshing(): boolean {
    return this.state === SmartRefreshState.Refreshing;
  }

  private isOverTrigger(): boolean {
    return this.state === SmartRefreshState.PullDownReleasing;
  }

  private statusText(): string {
    if (this.state === SmartRefreshState.Refreshing) {
      return this.refreshingText !== '' ? this.refreshingText : '正在刷新…';
    }
    if (this.state === SmartRefreshState.PullDownReleasing) {
      return this.releaseText !== '' ? this.releaseText : '释放立即刷新';
    }
    if (this.state === SmartRefreshState.RefreshFinish) {
      return this.finishText !== '' ? this.finishText : '刷新完成';
    }
    return this.pullingText !== '' ? this.pullingText : '下拉可以刷新';
  }
}
