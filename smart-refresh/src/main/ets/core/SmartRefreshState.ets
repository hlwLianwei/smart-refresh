/**
 * Refresh state machine, aligned with SmartRefreshLayout's RefreshState.
 */
export enum SmartRefreshState {
  /** Idle, initial state */
  None = 0,
  /** Finger pulling down, header is following the finger */
  PullDown = 1,
  /** Pulled below the trigger height, release to refresh */
  PullDownReleasing = 2,
  /** Refreshing, header is fixed at the refresh height */
  Refreshing = 3,
  /** Refresh finished, header is closing */
  RefreshFinish = 4,
  /** Finger pulling up, footer is following the finger */
  PullUp = 5,
  /** Pulled above the trigger height, release to load more */
  PullUpReleasing = 6,
  /** Loading more, footer is fixed at the loading height */
  Loading = 7,
  /** Load more finished, footer is closing */
  LoadFinish = 8,
  /** Horizontal axis locked, no refresh gesture allowed */
  Horizontal = 9
}

/**
 * Refresh action that triggers state change.
 */
export enum RefreshAction {
  PullDown = 0,
  PullUp = 1,
  AutoRefresh = 2,
  AutoLoadMore = 3
}
