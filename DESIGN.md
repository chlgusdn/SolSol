# DESIGN.md — 디자인 규칙

> View와 DesignSystem을 작성·수정할 때 따르는 규칙입니다. 코드 규칙은 [`RULE.md`](RULE.md), 진입점은 [`AGENTS.md`](AGENTS.md)를 보세요.
>
> **기준 원본**: 이 문서 + 「쏠쏠 UI/UX 기획서 v1.0」(2026.08.04). 프로토타입·디자인 시스템 번들과 값이 다르면 **이 문서가 우선**합니다.
> 이 문서의 토큰은 DesignSystem 코드와 1:1로 대응합니다. 값을 바꾸면 코드와 이 문서를 함께 바꿉니다.

## 1. 원칙
- **숫자가 주인공** — 금액·날짜 숫자는 Moneygraphy-Pixel로 크게. 장식보다 숫자의 가독성이 먼저다
- **그레이스케일 + 포인트 컬러** — 평상시 UI는 무채색 바탕에 텍스트·아이콘·작은 태그에만 색을 쓴다. 헤더·넓은 면을 브랜드 컬러로 채우지 않는다
- **글자는 배경 대비 4.5:1 이상** — 초록 글자는 `primaryStrong`, 경고 글자는 `warningText`. 옅은 `primary`·`warning`·카테고리 색은 면·아이콘에만
- **빨강은 주의·위험·삭제에만 쓴다** — 지출 금액·아이콘은 검정(`expense` = `textPrimary`)이다. 톤다운 레드(`caution`)는 입력 오류·글자수 초과·삭제·사용률 경고에, 고채도 레드(`danger`)는 텅장방지 **위험·초과 단계에만** 쓴다
- **수입 그린 / 지출 검정 + 부호** — 색만으로 의미를 전달하지 않고 `+` / `-`를 함께 쓴다
- **토큰만 쓴다** — 색상·폰트·간격·라운드·그림자·모션에 매직 넘버를 쓰지 않는다
- **라이트 모드만** — 다크 토큰이 확정될 때까지 앱은 라이트로 고정한다 (`UIUserInterfaceStyle = Light`)

## 2. DesignSystem 구조

```
Projects/DesignSystem/
├── Resources/
│   ├── Colors.xcassets              # 색상 에셋
│   ├── Moneygraphy-Pixel.otf        # 디스플레이 폰트
│   └── Moneygraphy-Rounded.ttf      # 본문 폰트
└── Sources/
    ├── Foundation/
    │   ├── Tokens/                  # Font+SD, SDSpacing, SDRadius, SDShadow, SDOpacity, SDSize, Animation+SD(SDDuration, SDScale)
    │   └── SDIcon.swift             # 아이콘 → SF Symbol 매핑
    ├── Styles/                      # SDButtonStyle
    ├── Modifiers/                   # sdScreen, sdCard, sdToast, sdSheet(Style), sdShake  (sdShadow는 Tokens/SDShadow)
    └── Components/                  # SDAmountText, SDTopBar, SDCategoryChip, SDTransactionRow, SDEmptyState, SDCategoryColor, SDPageIndicator, SDProgressRing, SDCalendar, SDKeypad, SDFlowLayout
        └── Charts/                 # SDBarChart, SDLineChart, SDDonutChart, SDChartPoint
```

- 모든 컴포넌트·스타일·모디파이어는 **`SD` 접두사**
- DesignSystem은 TCA·Domain을 모른다 — 값(`Int`, `String`, `Color`, 클로저)만 받는다
- 기본 컨트롤을 감싼 새 View보다 `ButtonStyle`, `ViewModifier`를 우선한다
- 두 개 이상의 Feature에서 같은 UI가 나오면 DesignSystem 컴포넌트로 올린다
- View가 아닌 값 모음(팔레트·크기 등)은 `Components/`가 아니라 `Foundation/Tokens/`에 둔다 — `SDCategoryColor`는 옮길 대상이다 (RULE.md §2 "아직 규칙을 따르지 않는 기존 코드")
- `Components/` 안에서는 같은 종류가 3개 이상일 때만 하위 폴더로 묶는다 (예: `Charts/`)
- 모든 공개 컴포넌트는 `#Preview`를 제공하고 큰 Dynamic Type(`.xxxLarge`)을 확인한다

## 3. 색상
Tuist가 생성한 `DesignSystemAsset.<name>.swiftUIColor`로만 쓴다. `Color.red`, `Color(hex:)`, RGB 리터럴 금지.
새 색상은 `Resources/Colors.xcassets`에 colorset으로 추가하고 `tuist generate`한다.

### 브랜드 · 의미
| 이름 | 값 | 용도 |
|------|----|------|
| `primary` | `#13AD5C` | 브랜드 초록 — 면·아이콘·선택 표시(오늘 날짜 원, 진행 바, 아이콘 틴트). **글자와 흰 글자 버튼 배경에는 쓰지 않는다** (흰 글자 대비 2.9:1) |
| `primaryStrong` | `#0C8645` | 진한 초록 — 초록 글자, 텍스트 버튼, CTA 버튼 배경, 선택된 탭, 예산 아낌 결과. 흰 배경·흰 글자 모두 대비 4.5:1 이상 |
| `income` | `#0C8645` | 수입 금액·아이콘 (글자이므로 `primaryStrong`과 같은 값) |
| `expense` | `#000000` | 지출 금액·지출 아이콘·입력 화면 지출 토글·"+ 지출 추가" 아이콘. 값은 `textPrimary`와 같다 (`-` 부호로 수입과 구분) |
| `caution` | `#E5484D` | 주의·파괴 — 입력 검증·불러오기 오류 문구, 글자수 초과 카운터, 스와이프 삭제, 예산 사용률 80% 초과 바, 파괴적 버튼. **넓은 면 채우기 금지** |
| `danger` | `#DC1010` | 텅장방지 **위험·초과 단계 전용** (다이얼·배너·만기 초과 결과) |
| `warning` | `#EBA326` | 텅장방지 경고 단계의 면·아이콘·마커. 글자에 쓰지 않는다 |
| `warningText` | `#9A5B00` | 경고 단계 글자 (흰 배경 5.4:1, 연노랑 배너 5.1:1) |

### 표면 · 텍스트
| 이름 | 값 | 용도 |
|------|----|------|
| `background` | `#F9F9F9` | 화면 배경 |
| `surface` | `#FFFFFF` | 카드, 시트, 셀 |
| `surfaceDark` | `#1C1C1E` | 입력·통계 헤더 (무채색 원칙) |
| `textPrimary` | `#000000` | 본문, 제목 |
| `textSecondary` | `#596068` | 보조 설명, 라벨, 설정 섹션 제목, 미분류 칩 글자 |
| `textTertiary` | `#B5BEC6` | 플레이스홀더, 장식 보조 (정보를 담는 글자에는 쓰지 않는다 — 대비 1.9:1) |
| `inactive` | `#767E87` | **꺼진 탭과 아이콘에만** — 선택하지 않은 탭, 행 끝 `›` (흰 배경 4.1:1, UI 요소 3:1 충족) |
| `border` | `#F4F4F4` | 카드·칩 테두리, 구분선 |
| `onPrimary` | `#FFFFFF` | `primaryStrong` · `surfaceDark` 위 텍스트, **어두운 헤더(`surfaceDark`) 위 버튼** |

- **어두운 헤더 예외**: 어두운 헤더(`surfaceDark`) 위 버튼(뒤로가기 등)은 `primaryStrong`이 아니라 `onPrimary`를 쓴다. `surfaceDark` 위 `primaryStrong`은 대비 3.66:1, `onPrimary`는 17.0:1이다. `#0C8645`(`primaryStrong`)는 밝은 배경의 글자와 버튼에 쓴다는 원칙(ADR 22.14)은 그대로 유지한다

### 차트 · 캘린더
| 이름 | 값 | 용도 |
|------|----|------|
| `chartIncome` | `#8979FF` | 차트 수입 (글로우 포함) |
| `chartExpense` | `#FF928A` | 차트 지출 (글로우 포함). **통계 차트의 지출 계열(#FF928A)은 지출 검정 통일의 예외** — 수입(`chartIncome`)과 구분되도록 코랄을 유지하고, 차트 밖 지출 금액 텍스트만 검정으로 쓴다 |
| `calendarSunday` | `#FF8A80` | 캘린더 일요일 |
| `calendarSaturday` | `#82B1FF` | 캘린더 토요일 |

### 카테고리 팔레트 (`SDCategoryColor`)
사용자가 카테고리를 만들 때 고르는 6색 (ADR 22.15 — 빨강 제거, 수입 초록 비중복). DB에는 **키 문자열**(`orange`, `brown` …)로 저장하고 `SDCategoryColor(rawValue:)`로 색을 얻는다. **점·막대·아이콘 배경에만 쓰고 글자에는 쓰지 않는다.**

| 키 | 값 | 기본 매핑 | 키 | 값 | 기본 매핑 |
|----|----|----------|----|----|----------|
| `orange` | `#E67E22` | 식비 | `purple` | `#8E44AD` | 쇼핑 |
| `brown` | `#8D6E63` | 카페 | `teal` | `#16A085` | 레저 |
| `blue` | `#2E86DE` | 교통 | `indigo` | `#4A69BD` | 구독 |

- 팔레트 외 시스템 전용 색: `brand`(`#13AD5C`, 수입 전용), `gray`(`#596068`, 숨은 "미분류" 전용 — 칩 글자 `textSecondary` + 10% tint 배경)
- 연한 배경(선택된 칩, 아이콘 원형 배경)은 색 토큰에 `SDOpacity.tint`(10%)를 곱해 만든다

## 4. 타이포그래피
두 가지 머니그라피 폰트만 쓴다. 시스템 폰트·Inter 금지. 모든 토큰은 `Font.custom(_:size:relativeTo:)`로 만들어 **Dynamic Type을 따른다**.
머니그라피는 굵기가 하나뿐이다 — `.bold()` / `.weight()`로 강조하지 말고 크기·색으로 강조한다.

### 디스플레이 — Moneygraphy-Pixel (금액, 제목, 날짜 숫자)
| 토큰 | 크기 | 기준 | 용도 |
|------|------|------|------|
| `.sd.displayHero` | 44 | `.largeTitle` | 입력 금액, 다이얼 D-day |
| `.sd.displayTitle` | 36 | `.largeTitle` | 화면 큰 제목("통계"), 요약 총액 |
| `.sd.displayHeadline` | 26 | `.title` | 인사이트 문구, 월 표시("2025년 1월") |
| `.sd.displayBody` | 18 | `.headline` | 카드·리스트 금액, 상단 바 제목, 빈 상태 제목 |
| `.sd.displayCaption` | 14 | `.subheadline` | 캘린더 날짜·일별 금액 |

### 본문 — Moneygraphy-Rounded
| 토큰 | 크기 | 기준 | 용도 |
|------|------|------|------|
| `.sd.title` | 20 | `.title3` | 섹션 제목, 시트 제목 |
| `.sd.headline` | 18 | `.headline` | CTA 버튼, 강조 행 |
| `.sd.body` | 16 | `.body` | 기본 본문, 입력 필드, 행 제목 |
| `.sd.callout` | 14 | `.callout` | 보조 본문, 칩 |
| `.sd.footnote` | 12 | `.footnote` | 라벨, 날짜 헤더 |
| `.sd.caption` | 11 | `.caption` | 최소 크기 — 이보다 작게 쓰지 않는다 |

- 금액에는 항상 `.monospacedDigit()`을 붙인다
- 폰트 에셋(`DesignSystemFontFamily`)은 `Font+SD.swift`에서만 접근한다

## 5. 간격 · 라운드 · 그림자 · 크기

### `SDSpacing` (4pt 그리드)
| `.xxs` | `.xs` | `.s` | `.m` | `.l` | `.xl` | `.xxl` | `.xxxl` | `.huge` |
|---|---|---|---|---|---|---|---|---|
| 2 | 4 | 8 | 12 | 16 | 20 | 24 | 32 | 48 |

- 화면 좌우 여백 `SDSpacing.page` = 24, 카드 사이 간격 `SDSpacing.cardGap` = 8

### `SDRadius`
| 토큰 | 값 | 용도 |
|------|----|------|
| `.xs` | 4 | 칩, 태그, 차트 막대 |
| `.s` | 8 | CTA 버튼, 리스트 행, 입력 필드 |
| `.m` | 12 | 일반 카드, 토스트 |
| `.l` | 16 | 메인 카드 (요약, 캘린더) |
| `.sheet` | 24 | 바텀시트 상단 |
| `.drawer` | 28 | 통계 화이트 시트 상단 |
| `.pill` | 999 | 원형, 알약형 |

### `SDShadow`
| 토큰 | 값 | 용도 |
|------|----|------|
| `.card` | y 2, blur 12, 검정 5% | 일반 카드 |
| `.floating` | x 2, y 16, blur 19, 검정 9% | 캘린더 카드, 떠 있는 요소 |
| `.glow(color)` | y 9, blur 18, 색 40% | 차트 선·막대 글로우 |

### `SDSize` · `SDOpacity`
| 토큰 | 값 | | 토큰 | 값 |
|------|----|-|------|----|
| `SDSize.ctaHeight` | 54 | | `SDOpacity.disabled` | 0.45 |
| `SDSize.touchTarget` | 44 | | `SDOpacity.dim` | 0.4 (시트 딤) |
| `SDSize.iconS / M / L` | 16 / 20 / 24 | | `SDOpacity.toast` | 0.85 |
| `SDSize.iconXL / XXL` | 40 / 48 | | `SDOpacity.tint` | 0.10 (연한 배경) |
| `SDSize.borderThin / Thick` | 1 / 1.5 | | `SDOpacity.onDarkTrack` | 0.22 (어두운 헤더 위 토글 트랙) |
| `SDSize.toastBottomOffset` | 150 | | | |
| `SDSize.navigationBackIcon` | 17 (직접 만든 뒤로가기 화살표 — 기본 뒤로가기와 같은 크기) | | | |
| `SDSize.navigationBackInset` | 8 (iOS 18~25에서 직접 만든 뒤로가기를 기본 뒤로가기 자리로 당기는 거리) | | | |

- 터치 영역은 최소 44×44 (캘린더 셀은 열 너비 기준 예외). 뒤로가기는 16pt 아이콘 + 44 영역
- 아이콘 크기는 `.font(.system(size: SDSize.iconX))`로 정한다 (SF Symbol 크기 지정용 — 텍스트에는 시스템 폰트 금지)

## 6. 모션 · 햅틱

| 토큰 | 값 | 용도 |
|------|----|------|
| `Animation.sd.quick` | snappy 0.2s | 눌림, 선택 |
| `Animation.sd.standard` | easeOut 0.25s | 시트·토스트 등장(fadeUp), 금액 변화 |
| `Animation.sd.shake` | 0.5s | 금액 상한 초과 흔들림 (`.sdShake(trigger:)`) |
| `SDDuration.toast` | 2.2s | 토스트 자동 소멸 |
| `SDDuration.saveToNavigate` | 0.65s | 저장 토스트 후 화면 이동 지연 |

- 숫자가 바뀌면 `.contentTransition(.numericText(value:))`
- 햅틱은 `.sensoryFeedback(_:trigger:)`로 한다. 한 번으로 약한 **텅장방지 경고·위험·초과 알림만** `.sdHapticPattern(_:trigger:)` 연속 패턴을 쓴다 — `.warning`(경고음 + 강한 진동 2번), `.danger`(오류음 + 강한 진동 3번), 간격 0.14초. 기획서의 UIKit 용어는 아래처럼 옮긴다

| 기획서 | SwiftUI | 사용처 |
|--------|---------|--------|
| `selectionChanged` | `.selection` | 날짜 선택, 슬라이드, 차트 마커 인덱스 변경. **탭 전환에는 햅틱을 내지 않는다** (HIG: 탐색 햅틱 자제) |
| `impactOccurred(.light)` | `.impact(weight: .light)` | 키패드, 월 이동, 모듈 카드 |
| `impactOccurred(.medium)` | `.impact(weight: .medium)` | 온보딩 시작 CTA |
| `notificationOccurred(.success)` | `.success` | 저장 완료 |
| `notificationOccurred(.warning)` | `SDHapticPattern.warning` | 지출 저장으로 텅장방지 경고선을 넘을 때 (예산마다 1회) |
| `notificationOccurred(.error)` | `.error` / `SDHapticPattern.danger` | 금액 입력 초과 / 텅장방지 위험·초과선을 넘을 때 (예산마다 1회) |

- 연속 입력(차트 드래그)은 **값이 바뀔 때만** 햅틱을 낸다

## 7. 아이콘 (`SDIcon`)
디자인의 Lucide 스타일 아이콘은 SF Symbol로 대응한다. 직접 `Image(systemName:)`을 쓰지 말고 `SDIcon`을 쓴다 (`SDIcon.plus.image`).

| 디자인 | SDIcon | SF Symbol |
|--------|--------|-----------|
| ArrowLeft (뒤로) | `.back` | `chevron.left` |
| ChevronRight | `.chevronRight` | `chevron.right` |
| Plus | `.plus` | `plus` |
| Close | `.close` | `xmark` |
| CheckBold | `.check` | `checkmark` |
| Calendar | `.calendar` | `calendar` |
| BarChart | `.barChart` | `chart.bar` |
| TrendingUp | `.trendingUp` | `chart.line.uptrend.xyaxis` |
| PieChart | `.pieChart` | `chart.pie` |
| Settings | `.settings` | `gearshape` |
| Tag | `.tag` | `tag` |
| Clock | `.clock` | `clock` |
| DollarSign | `.money` | `wonsign` |
| Info | `.info` | `info.circle` |
| AlertTriangle | `.alert` | `exclamationmark.triangle` |
| Pocket (텅장방지) | `.budget` | `shield.lefthalf.filled` |
| RefreshCw (고정 지출) | `.repeat` | `arrow.clockwise` |
| Receipt (고정 지출 카드) | `.receipt` | `list.bullet.rectangle` |
| Delete (키패드 ⌫) | `.deleteBackward` | `delete.backward` |
| 카테고리: 식비 / 카페 / 교통 / 쇼핑 / 레저 | `.food` / `.cafe` / `.transport` / `.shopping` / `.leisure` | `fork.knife` / `cup.and.saucer` / `bus` / `bag` / `figure.walk` |

- 카테고리 아이콘은 Domain `TransactionCategory.iconKey`에 **case 이름**으로 저장하고 `SDIcon(key:)`로 찾는다 (모르는 키는 `.tag`)

## 8. 컴포넌트

| 이름 | 사용법 | 규격 |
|------|--------|------|
| `SDButtonStyle` | `.buttonStyle(.sdPrimary)` / `.sdPrimaryCompact` / `.sdPrimarySmall` / `.sdSecondary` / `.sdText` | primary: `primaryStrong` 배경 + `onPrimary` 글자, 전체 너비, 높이 54, `SDRadius.s`, `.sd.headline`. compact: 내용 너비, 높이 44. small: 카드·배너 안 버튼, `.sd.callout`, 보이는 높이 약 32 + 터치 영역 44. secondary: `surface` + `border` 테두리. text: 배경 없음, `primaryStrong` 글자. 비활성 `SDOpacity.disabled` |
| `SDAmountText` | `SDAmountText(12_000, style: .signed, font: .sd.displayBody)` | `.plain` / `.signed`(부호 + 수입 `income`·지출 `expense`(검정) 색) / `.income` / `.expense`. Pixel 폰트, 숫자 전환 애니메이션 |
| `SDTopBar` | `SDTopBar(title:, style: .light/.dark, onBack:, trailing:)` | 뒤로가기 44 영역 + 가운데 제목 + 우측 액션. `.dark`는 `surfaceDark` 배경 |
| `SDCategoryChip` | `SDCategoryChip("식비", color: .red, icon: .food, isSelected:)` | 색 점 + 라벨, `SDRadius.pill`, 선택 시 색 테두리 + tint 배경. `icon`을 주면 색 점 대신 색 원 안 흰 아이콘 (상세·카테고리 미리보기) |
| `SDTransactionRow` | `SDTransactionRow(title:, subtitle:, amount:, color:, icon:)` | 좌측 색 원형 아이콘 + 제목/부제 + 우측 금액 |
| `SDEmptyState` | `SDEmptyState(icon:, title:, message:, actionTitle:, action:)` | 원형 tint 아이콘 + Pixel 제목 + 안내 + 선택적 버튼 |
| `SDPageIndicator` | `SDPageIndicator(count: 4, current: $page)` | 현재 페이지는 `primary` 막대(너비 24), 나머지는 `textTertiary` 점(8). 표시 전용(탭 없음 — 점마다 44 영역 불가). VoiceOver는 조절 요소로 이동 |
| `SDProgressRing` | `SDProgressRing(progress: 0.7, color:) { 가운데 내용 }` | 12시 방향부터 시계 방향으로 채움. 트랙은 색의 `SDOpacity.tint`, 선 두께 기본 `SDSpacing.m`, 둥근 끝 |
| `SDCalendar` | `SDCalendar(month:, today:, selection:, amount: { SDCalendar.Amount(text:, accessibilityText:) }, onSelect:)` | 일요일 시작 7열. 오늘은 `primary` 원, 선택일은 `primary` 링(`selectionStyle: .ring`, 기본). 날짜를 고르는 달력(예산 시작일·만기일 인라인 달력)은 `selectionStyle: .filled` — 선택일은 `primaryStrong` 원 + `onPrimary` 글자(4.65:1), 오늘은 `primaryStrong` 글자만. 날짜 아래 `textSecondary` 금액(`compactFormatted` — "1.2만"). 칸 높이 44, 폭은 열 너비. `range:`를 주면 기간 선택 모드(양 끝 `primary` 원, 사이 연한 `primary`) |
| `SDKeypad` | `SDKeypad { key in … }` | 3×4 (1…9, 00, 0, ⌫), Pixel 숫자, 키 높이 54. 누름 시 `border` 배경 |
| `SDFlowLayout` | `SDFlowLayout(spacing:) { 칩들 }` | 폭이 다른 요소를 가로로 채우고 넘치면 줄바꿈 (카테고리 칩) |
| `SDBarChart` / `SDLineChart` | `SDBarChart(points:, averageIncome:, averageExpense:, selection:)` | Swift Charts. 수익 `chartIncome` · 지출 `chartExpense` + 글로우, 평균은 점선. 드래그하면 세로 마커 + 툴팁(칸 제목·수익·지출). x축 라벨은 최대 7개, y축은 축약 금액 |
| `SDDonutChart` | `SDDonutChart(slices:)` | 비중 도넛 + 범례(이름·%). 색 없는 조각(기타)은 `textTertiary` |
| `.sdCard(_:radius:padding:)` | `.sdCard()` / `.sdCard(.floating, radius: SDRadius.l)` | `surface` 배경, 기본 여백 `SDSpacing.l`, 기본 그림자 `.card` |
| `.sdScreen()` | 화면 루트 | `background` 전체 배경 |
| `.sdToast(_:)` | `.sdToast($message)` | 하단 150pt 위 중앙, 검정 85%, `SDRadius.m`, `.sd.callout`, 2.2초 후 자동 닫힘 |
| `.sdSheet(isPresented:)` / `.sdSheetStyle()` | `.sdSheet(isPresented: $on) { … }` · TCA: `.sheet(item: $store.scope(…)) { SheetView(store:).sdSheetStyle() }` | 시스템 sheet + 상단 `SDRadius.sheet` + 드래그 핸들 + 내용 높이 detent |
| `.sdShake(trigger:)` | `.sdShake(trigger: count)` | 좌우 흔들림 0.5s |
| `.sdHapticPattern(_:trigger:)` | `.sdHapticPattern(.danger, trigger: count)` | 연속 햅틱 패턴 (텅장방지 알림 전용) |

- 금액은 반드시 `SDAmountText` 또는 `Int.wonFormatted` / `signedWonFormatted`(Core)로 표시한다
- 영수증 카드는 고정 지출 화면을 만들 때 DesignSystem에 추가한다. 예산 다이얼은 `SDProgressRing`을 쓴다

## 9. 화면 패턴 (기획서 요약)
- **온보딩**: 첫 실행에만 표시. 4장 가로 스와이프(`TabView` page 스타일) + `SDPageIndicator` + 하단 CTA("다음" → 마지막 장 "이제부터 시작!") + 우상단 `.sdText` "건너뛰기"(마지막 장에서 숨김). 완료·건너뛰기 시 `SettingsClient.completeOnboarding()`. 앱 시작 시 완료 여부를 확인하는 동안은 빈 배경만 보여 홈이 깜빡이지 않게 한다. 그림 속 정보 글자도 4.5:1 기준을 지킨다 — "만기까지"는 `textSecondary`(흰 배경 6.37:1). 첫 장의 "쏠쏠"은 로고타입이라 대비 기준 예외로 브랜드 `primary`를 쓴다
- **홈**: 월 이동(← 2025년 1월 →) → 선택일 지출 카드("오늘 지출" / "1월 15일 지출" + 이번달 총 지출) → `SDCalendar` → "지출 추가" → "고정 지출 관리 ›" 한 줄 카드(`.sdCard`, push) → 인사이트 배너(지난달 대비 지출 증감) → 선택일 거래 + "전체보기". 월 이동은 이번 달까지만 가능하다(이번 달에서는 → 숨김). 월을 옮기면 오늘이 있는 달은 오늘, 아니면 1일을 선택한다. 내비게이션 바는 숨기고, 월 이동은 스크롤 밖에 고정해 카드가 상태 표시줄 영역을 넘지 않게 한다
- **지출 리스트**: 상단 제목 "2025년 1월"(홈에서 보던 달) → 요약 카드(총 지출, 예산 사용률 바 + "예산 X원의 N%", 수입) → 날짜별 그룹(헤더 "2025.01.15 (수)" + 그날 지출) → 하단 고정 "내역 추가". 예산 사용률은 **예산 기간(시작일~만기일) 지출** 기준. 예산이 없으면 "아직 예산을 설정하지 않았어요" + "설정하기". 행을 누르면 거래 상세, 왼쪽으로 밀면 삭제(확인 알림)
- **통계**: [통계] 탭 루트(뒤로가기 없음). `surfaceDark` 헤더("통계" + 안내) 아래 흰 시트(상단 `SDRadius.drawer`). 기간 칩(최근 7일·14일·30일·직접 선택, 항상 보임, 선택 칩 `primaryStrong` 배경 + `onPrimary` 글자, 기본 최근 7일) + 아래 기간 문구("2026.09.18 ~ 2026.09.24") → 탭(평균·추세·지출 보고) → Pixel 인사이트 → 차트 → 가장 큰 수익·지출, 자주 사용된 지출. 차트 한 칸은 기간이 14일 이하면 하루, 90일 이하면 7일(주), 넘으면 한 달(PRD 3.1). 평균 탭은 "하루(주·월) 평균 지출·수입" + 막대 + 평균 점선. 추세 탭은 앞·뒤 절반 평균 지출 비교 문구. 지출 보고는 상위 4개 카테고리 + 기타. "직접 선택" 시트("기간 직접 선택"): 범위 캘린더(첫 탭 시작, 둘째 탭 종료, 거꾸로면 자동 교체, 같은 날 두 번 = 하루, 오늘 이후는 흐리게·선택 불가) + 최대 365일(넘으면 `caution` 안내 + 확인 비활성) + "이 기간으로 볼게요". 직접 고르면 칩 선택이 풀린다
- **텅장방지**: [예산] 탭 루트(뒤로가기 없음, 탭 이름 "예산" / 화면 제목 "텅장 방지"). 상단 "텅장 방지" + ⚙ 메뉴(예산 설정 / 예산 삭제 + 확인). `SDProgressRing` 다이얼 — 링은 **남은 기간 비율**(남은 날 ÷ 시작일~만기일), 색은 사용률 단계, 가운데 "만기까지 N일" + 만기일 → 단계 배너("경고 · 예산의 75% 사용", 초과면 "초과 · 예산보다 20% 더 썼어요" + 작게 넘은 금액) → 예산 사용 현황(경고·위험 표시 막대, 지출 금액·남은 예산, 넘으면 "초과 금액") → "지출 추가"(`.sdSecondary`). 사용률은 예산 기간 지출 기준. 예산이 없으면 점선 원 + "아직 예산이 없어요" + "예산 설정하기". **만기가 지나면** "이번 예산이 끝났어요" 결과 — Pixel로 "예산보다 20% 더 썼어요 😞" / "15% 아꼈어요 👏" / "딱 맞게 썼어요 👍" + 예산·쓴 돈·차이 + "새 예산 설정하기"
- **예산 설정**: "내가 설정한 예산" + (새 예산이면) **직전 예산 결과 카드**("지난번엔 예산보다 20% 더 썼어요 😞"(`danger` 톤) 또는 "15% 아꼈어요 👏" + 작게 "1,000,000원 중 1,200,000원 · 이번엔 꼭 지켜 보아요") + 행 5개(예산 금액·시작일·만기일·위험 알림 금액·경고 알림 금액) → 알림 구간 미리보기 → 하단 "저장하기". 금액 행은 **예산 금액 입력 화면을 push**(탭바 숨김, `surfaceDark` 헤더 + 제목 = 행 이름 + 큰 금액 + `+10만/+50만/+100만` 칩 + `SDKeypad` + "확인" → 돌아와 그 행에 반영), 날짜 행은 **행 아래에 달력이 펼쳐진다**(월 이동 + 날짜를 누르면 바로 반영되고 접힘, 다른 날짜 행을 누르면 그쪽으로 옮겨 펼침). 바텀시트는 쓰지 않는다. 새 예산은 오늘 ~ 이번 달 말일로 시작. 만기 지난 예산은 새 예산을 저장할 때 결과로 기록한다. 예산 금액을 바꾸면 손대지 않은 경고·위험 금액은 70·90%로 다시 맞춘다. 제약(0 < 경고 < 위험 ≤ 예산, 시작일 ≤ 만기일)을 어기면 문구를 보이고 저장을 막는다. 저장 → "예산을 저장했어요" → 0.65초 후 들어온 화면으로 돌아간다(예산 탭이면 텅장방지, 지출 리스트에서 왔으면 그 리스트)
- **예산 결과 표시**: 끝난·초과한 예산은 금액보다 **예산 대비 비율**을 먼저 보여준다(예산 크기와 상관없이 비교되도록). (쓴 돈 − 예산) ÷ 예산을 반올림하되 조금이라도 넘거나 남았으면 0%로 표시하지 않는다. 금액은 보조로 작게
- **텅장방지 알림**: 지출을 저장해 경고·위험·초과선을 **새로 넘으면** 저장 토스트 대신 알림 토스트("경고 금액을 넘었어요. 지출에 주의해요" 등) + `.sdHapticPattern`. 이미 알린 단계는 예산마다 기록해 다시 알리지 않고, 예산을 다시 저장하면 초기화한다
- **내비게이션**: 4탭 `TabView` — **홈**(`.calendar`) / **통계**(`.barChart`) / **예산**(`.savings`) / **설정**(`.settings`). 선택 탭 `primaryStrong`, 나머지 `inactive`, 탭 전환 햅틱 없음. 탭마다 자체 내비게이션 스택을 갖고 탭을 오가도 유지한다. 탭 루트에는 뒤로가기가 없고, 하위 화면(지출 리스트, 거래 입력·수정, 예산 설정, 고정 지출)만 push + 좌상단 뒤로가기. 탭바 중앙 `+` 버튼은 두지 않는다. 선택된 탭을 다시 누르면 그 탭의 첫 화면으로 돌아간다. 입력 화면(거래 입력, 카테고리 추가·편집, 예산 설정, 예산 금액 입력)은 탭바를 숨긴다. **이 4개 입력 화면은 내용이 바뀐 상태에서 나갈 때 "작성 중인 내용을 버릴까요?" 확인창을 띄운다**(팀장 결정, PR3에서 공통 방식으로 구현): 바뀐 상태면 기본 뒤로가기를 숨기고 직접 만든 ← 버튼 + 확인창을 쓰며, 밀어서 뒤로가기도 막는다. 바뀐 게 없으면 기본 뒤로가기 그대로. 직접 만든 ← 버튼은 기본 뒤로가기와 같은 크기(`SDSize.navigationBackIcon`)·같은 자리에 두어, 내용이 바뀌는 순간 화살표가 움직이지 않는다 — iOS 18~25는 `SDSize.navigationBackInset`만큼 당기고 터치 영역 44 이상을 직접 주며, iOS 26부터는 툴바가 그리는 44 유리 원에 아이콘만 넘긴다(`SDDiscardBackModifier` 한 곳에서 분기)
- **입력 화면**: push. `surfaceDark` 헤더(← / 수익·지출 토글 / ✓ 저장, 금액 0이면 비활성) + Pixel 금액 + 지출 카테고리 칩(+ 카테고리 추가 → 카테고리 추가 화면 push, 저장하면 돌아와 새 카테고리 선택) + 제목·메모·날짜 카드 + 고정 지출 체크 + `SDKeypad`. 토글은 포인트 색만 바꾸고 헤더 배경은 그대로. 날짜는 홈에서 고른 날(리스트에서는 오늘)로 시작하고 날짜 행을 누르면 카드 안에 달력이 펼쳐진다(바텀시트 없음, 날짜를 고르면 접힘). **키패드·달력·시스템 키보드는 한 번에 하나만** 열린다: 새 입력은 키패드가 열린 채, 수정은 닫힌 채 시작하고, 금액을 누르면 키패드가 열린다. 수정도 같은 화면(삭제는 리스트 스와이프만). 상한 초과 시 흔들림 + 토스트 + `.error` 햅틱
- **거래 상세**: push(탭바 보임). 상단 "거래 상세" + 우측 "수정"(`primaryStrong`). 금액 히어로 카드(`SDAmountText` `.signed` — 지출 검정 `-`, 수입 진한 초록 `+`) + 아이콘 카테고리 칩 → 정보 카드(제목·날짜 `yyyy.MM.dd (E)`·고정 지출(지출만)·메모 전문 줄바꿈, 라벨 `textSecondary`) → 하단 "내역 삭제"(`caution` 글자, `.destructive` 확인 알림 "이 내역을 삭제할까요?"). 수정 후 저장하면 상세로 돌아와 바뀐 내용을 보여주고, 삭제하면 들어온 화면으로 돌아간다
- **카테고리 관리**: push. "기본 카테고리"(6종, 삭제 불가 안내) / "내가 만든 카테고리" 섹션, 행 = 색 원 아이콘 + 이름 + `›`(`inactive`), 하단 고정 "카테고리 추가". 행을 누르면 편집
- **카테고리 추가·편집**: push(탭바 숨김). 실시간 미리보기 칩 → 이름(카운터 `n/8`, 초과 시 `caution` 카운터 + 저장 비활성, 한글 조합 중엔 자르지 않음, 빈 이름·공백만 있는 이름(한 번 고친 뒤 "카테고리 이름을 입력해 주세요")·중복(앞뒤 공백을 자르고 대소문자 무시)·예약어 "미분류" 막음. **글자 수는 유니코드 스칼라로 센다** — PRD 3.1의 `String.count`와 다르다. v2 스키마 `CHECK (length(name) BETWEEN 1 AND 8)`과 맞추기 위한 결정이며 한글 완성형은 같고, 국기·가족·피부색 이모지와 분해된 한글(NFD)처럼 여러 스칼라인 글자만 2자 이상으로 센다. 저장 값은 앞뒤 공백만 자르고 정규화하지 않는다) → 아이콘 4열 그리드(`SDIcon.categoryIcons` 8종, 선택 시 고른 색 배경 + 흰 아이콘) → 색 6종(`SDCategoryColor.palette`) → (사용자 카테고리 편집 시) "카테고리 삭제"(`caution`, `.destructive` 확인창 "기존 거래는 '미분류'로 바뀌어요", 기본 6종은 숨김) → 하단 "추가하기"/"저장"(편집). 편집은 바뀐 게 있어야 저장할 수 있다
- **설정**: [설정] 탭 루트(뒤로가기 없음, 1단계에서 알림 섹션 제외). 카드 섹션 3개 — **관리**(카테고리 관리 → push), **데이터**(데이터 초기화 — `caution` 텍스트, 단일 `.destructive` 확인창 1회로 삭제 범위·되돌릴 수 없음 명시, 단일 트랜잭션으로 거래·예산·지난 예산 결과·고정 지출·사용자 카테고리 삭제 + 기본 6종 원복 + 온보딩 유지, 완료 시 모든 탭 스택 초기화 후 홈 탭 이동 + 토스트), **앱 정보**(버전 정보 `vX.Y.Z`, 탭 시 무반응)
