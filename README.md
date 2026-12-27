# OpenSourceLicenses

[![CI](https://github.com/swift-man/OpenSourceLicensesView-macos/actions/workflows/ci.yml/badge.svg)](https://github.com/swift-man/OpenSourceLicensesView-macos/actions/workflows/ci.yml)

외부에서 준비한 오픈소스 라이선스 목록을 표시하는 Swift Package입니다. macOS에서는 `NavigationSplitView`로, tvOS에서는 섹션 목록과 전문 화면으로 보여줍니다.

패키지는 JSON 파일, 앱 번들, 로딩 정책을 소유하지 않습니다. 호스트 앱이 데이터를 로딩하고 현지화한 표시 문구와 함께 주입합니다.

```swift
import OpenSourceLicenses

let licenses = try JSONDecoder().decode(
  [OpenSourceLicense].self,
  from: licenseData
)

OpenSourceLicensesView(
  licenses: licenses,
  configuration: OpenSourceLicensesConfiguration(
    title: "오픈 소스 라이선스",
    noLicensesTitle: "라이선스 없음",
    noLicensesMessage: "포함된 라이선스가 없습니다.",
    selectLicenseTitle: "라이선스 선택",
    selectLicenseMessage: "목록에서 패키지를 선택하세요."
  )
)
```

## tvOS

tvOS에서는 목록을 섹션으로 묶어 넘기고, 항목을 고르면 라이선스 전문 화면으로 들어갑니다. 리모컨의 뒤로 버튼은 전문 화면에서는 목록으로, 목록에서는 `onDismiss`로 이어집니다. 화면은 배경을 그리지 않으므로 호스트 앱이 뒤에 둘 배경을 정합니다. 글자는 흰색이므로 어두운 배경 위에 올립니다.

```swift
OpenSourceLicensesView(
  sections: [
    OpenSourceLicenseSection(id: "content", title: "콘텐츠", licenses: contentLicenses),
    OpenSourceLicenseSection(id: "source", title: "소스 코드", licenses: licenses)
  ],
  configuration: OpenSourceLicensesConfiguration(title: "오픈 소스 라이선스"),
  onDismiss: { isPresented = false }
)
.background(Color.black.opacity(0.75).ignoresSafeArea())
```

섹션을 나누지 않으려면 `OpenSourceLicensesView(licenses:configuration:onDismiss:)`를 씁니다. `version`, `licenseFileName`, `repositoryURL`이 빈 문자열이면 그 값은 표시하지 않습니다.

- 섹션 `id`는 넘기는 섹션 전체에서 고유해야 하고 `/`를 넣지 않습니다.
- 초기화 인자는 플랫폼마다 다릅니다. macOS는 `init(licenses:configuration:)`, tvOS는 닫기 동작을 받는 `init(sections:configuration:onDismiss:)`와 `init(licenses:configuration:onDismiss:)`입니다. 두 플랫폼을 함께 지원하는 앱은 호출부를 `#if os(...)`로 나눕니다.
- 긴 전문은 화면보다 짧은 단위로 나누어 보여 주며, 리모컨으로 아래로 넘기면 다음 단위로 내려갑니다.
- 전문 화면이 열린 동안 `sections`가 바뀌면 열린 항목을 새 내용으로 바꾸고, 그 항목이 빠졌으면 목록으로 돌아갑니다.

## 요구 사항

- macOS 14 이상 또는 tvOS 17 이상
- Swift 6.0 이상

CI는 Xcode 16.0의 Swift 6.0과 현재 macOS toolchain에서 전체 SwiftUI 패키지를 빌드하고 테스트하며, 현재 toolchain으로 tvOS용 빌드와 tvOS 시뮬레이터용 테스트 빌드도 확인합니다. tvOS에서는 테스트를 컴파일만 하고 실행하지 않습니다.

멀티플랫폼 앱에서 macOS용 제품을 연결하면 Xcode가 iOS 빌드 중에도 패키지의 공통 소스를 컴파일할 수 있습니다. CI는 이 경로의 호환성을 위해 iOS 15를 배포 대상으로 지정해 공통 소스를 타입 검사합니다. 라이선스 화면은 macOS와 tvOS에서 제공합니다.

릴리스별 변경 사항은 [변경 이력](CHANGELOG.md)에서 확인할 수 있습니다.

## 라이선스

이 패키지는 [MIT License](LICENSE)로 배포됩니다.
