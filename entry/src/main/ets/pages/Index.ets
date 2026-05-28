import { SessionController, SessionState } from '../controller/SessionController';
import { PaceStatus, FoodCategory } from '../service/PaceEngine';

const COLOR_BG = '#121212';
const COLOR_TEXT_PRIMARY = '#E0E0E0';
const COLOR_TEXT_SECONDARY = '#9E9E9E';
const COLOR_STATUS_FAST = '#CF6679';
const COLOR_STATUS_GOOD = '#81C784';
const COLOR_STATUS_OBSERVING = '#90A4AE';
const COLOR_BTN_START = '#37474F';
const COLOR_BTN_END = '#2C2C2C';
const COLOR_TOGGLE_ACTIVE = '#546E7A';
const COLOR_TOGGLE_INACTIVE = '#1E1E1E';

@Entry
@Component
struct Index {
  @State mealDuration: number = 0;
  @State paceStatusLabel: string = 'Ready to Eat';
  @State sessionState: SessionState = SessionState.IDLE;

  @State selectedCategory: FoodCategory = FoodCategory.SOLID;

  private controller: SessionController = SessionController.getInstance();

  aboutToAppear() {
    this.controller.setUpdateCallback((elapsedTime, state, paceStatus) => {
      this.mealDuration = elapsedTime;
      this.sessionState = state;

      if (state === SessionState.IDLE) {
        this.paceStatusLabel = 'Ready to Eat';
      } else if (state === SessionState.RUNNING) {
        this.paceStatusLabel = paceStatus.toString();
      } else if (state === SessionState.ENDED) {
        this.paceStatusLabel = 'Meal Complete';
      }
    });
  }

  private formatDuration(seconds: number): string {
    const mins = Math.floor(seconds / 60);
    const secs = seconds % 60;
    return `${mins.toString().padStart(2, '0')}:${secs.toString().padStart(2, '0')}`;
  }

  private getStatusColor(): string {
    if (this.sessionState !== SessionState.RUNNING) return COLOR_TEXT_SECONDARY;
    if (this.paceStatusLabel === PaceStatus.FAST) return COLOR_STATUS_FAST;
    if (this.paceStatusLabel === PaceStatus.GOOD) return COLOR_STATUS_GOOD;
    return COLOR_STATUS_OBSERVING;
  }

  build() {
    Column() {
      Text(this.formatDuration(this.mealDuration))
        .fontSize(40)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLOR_TEXT_PRIMARY)
        .margin({ bottom: 4 })

      Text(this.paceStatusLabel)
        .fontSize(16)
        .fontWeight(FontWeight.Regular)
        .fontColor(this.getStatusColor())
        .margin({ bottom: 16 })
        .animation({ duration: 300, curve: Curve.EaseInOut })

      if (this.sessionState !== SessionState.RUNNING) {

        // Widened slightly to 85% and reduced font size to 12 to prevent "..." truncation
        Row() {
          Button('🥩 Solid')
            .onClick(() => this.selectedCategory = FoodCategory.SOLID)
            .backgroundColor(this.selectedCategory === FoodCategory.SOLID ? COLOR_TOGGLE_ACTIVE : COLOR_TOGGLE_INACTIVE)
            .fontColor(COLOR_TEXT_PRIMARY)
            .fontSize(12) // Reduced to fit
            .height(36)
            .layoutWeight(1)
            .borderRadius({ topLeft: 18, bottomLeft: 18, topRight: 0, bottomRight: 0 })

          Button('🥣 Soup')
            .onClick(() => this.selectedCategory = FoodCategory.SOUP)
            .backgroundColor(this.selectedCategory === FoodCategory.SOUP ? COLOR_TOGGLE_ACTIVE : COLOR_TOGGLE_INACTIVE)
            .fontColor(COLOR_TEXT_PRIMARY)
            .fontSize(12) // Reduced to fit
            .height(36)
            .layoutWeight(1)
            .borderRadius({ topLeft: 0, bottomLeft: 0, topRight: 18, bottomRight: 18 })
        }
        .width('85%')
        .margin({ bottom: 16 })

        Button($r('app.string.btn_start'))
          .onClick(() => this.controller.startSession(this.selectedCategory))
          .width('65%')
          .height(44)
          .backgroundColor(COLOR_BTN_START)
          .fontColor(COLOR_TEXT_PRIMARY)
          .borderRadius(22)
      } else {
        Button($r('app.string.btn_end'))
          .onClick(() => this.controller.endSession())
          .width('65%')
          .height(44)
          .backgroundColor(COLOR_BTN_END)
          .fontColor(COLOR_TEXT_PRIMARY)
          .borderRadius(22)
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(COLOR_BG)
  }
}