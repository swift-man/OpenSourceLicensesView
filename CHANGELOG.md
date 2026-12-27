# 변경 이력

이 프로젝트의 주요 변경 사항을 이 파일에 기록합니다.

형식은 [Keep a Changelog](https://keepachangelog.com/ko/1.1.0/)를 따르고,
버전은 [Semantic Versioning](https://semver.org/lang/ko/spec/v2.0.0.html)을 사용합니다.

## [Unreleased]

## [0.3.1] - 2026-12-27

### Fixed

- 멀티플랫폼 앱에서 iOS 16 미만을 대상으로 공통 코드를 컴파일할 때 저장소 주소 축약에 쓰는 정규식 때문에 빌드가 실패하던 문제 수정 (#18)

## [0.3.0] - 2026-12-24

### Added

- tvOS 17 이상에서 섹션 목록과 라이선스 전문 화면을 표시하는 `OpenSourceLicensesView` 제공
- 목록을 제목 아래 묶는 `OpenSourceLicenseSection` 공개 모델 제공
- 현재 toolchain으로 tvOS 빌드와 tvOS 시뮬레이터용 테스트 빌드를 확인하는 CI 작업 추가
- tvOS 전문 화면이 열린 동안 목록이 바뀌면 열린 항목을 새 내용으로 바꾸고, 항목이 빠지면 목록으로 복귀

### Changed

- 빈 목록 안내를 한 곳에 표시하고 창 너비에 맞춰 라이선스 상세 정보를 가로 또는 세로로 배치합니다.
- 제목 크기와 본문 행간을 조정하고 GitHub 저장소 링크를 소유자/저장소 이름으로 줄여 표시합니다.

## [0.2.0] - 2026-08-02

### Added

- 릴리스 버전을 한 줄로 확인할 수 있는 `VERSION.txt`와 누적 변경 이력 제공

### Changed

- GitHub Actions의 저장소 체크아웃을 `actions/checkout` v7.0.1로 갱신하고 전체 커밋 SHA로 고정

## [0.1.0] - 2026-08-02

### Added

- macOS 14 이상에서 사용할 수 있는 Swift 6 `OpenSourceLicenses` 라이브러리 제공
- 외부에서 준비한 라이선스 목록과 원문을 표시하는 `NavigationSplitView` 기반 UI 제공
- `Codable`, `Hashable`, `Identifiable`, `Sendable`을 지원하는 `OpenSourceLicense` 공개 모델 제공
- 호스트 앱이 모든 사용자 표시 문구를 주입할 수 있는 `OpenSourceLicensesConfiguration` 제공
- 빈 목록, 미선택 상태, 목록 교체 후 선택 동기화 처리 제공
- Swift 6.0 최소 툴체인과 현재 macOS 툴체인을 검증하는 GitHub Actions CI 제공
- actionlint 워크플로 린트, 유지보수 스크립트 검사, 버전 추적 자동화 제공
- Dependabot GitHub Actions 업데이트 설정 제공
- MIT License 적용

### Security

- 저장소 링크를 유효한 호스트가 있는 HTTP 또는 HTTPS URL로 제한

[Unreleased]: https://github.com/swift-man/OpenSourceLicensesView/compare/v0.3.1...HEAD
[0.3.1]: https://github.com/swift-man/OpenSourceLicensesView/compare/v0.3.0...v0.3.1
[0.3.0]: https://github.com/swift-man/OpenSourceLicensesView-macos/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/swift-man/OpenSourceLicensesView-macos/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/swift-man/OpenSourceLicensesView-macos/releases/tag/v0.1.0
