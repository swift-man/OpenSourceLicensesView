//
//  OpenSourceLicenseSection.swift
//  OpenSourceLicenses
//

import Foundation

/// 목록에서 제목 아래 함께 묶어 보여줄 라이선스 묶음입니다. (예: 컨텐츠, 소스코드)
public struct OpenSourceLicenseSection: Hashable, Identifiable, Sendable {
  /// 섹션을 구분하는 식별자입니다. 화면에 넘기는 섹션 전체에서 고유해야 하고 `/`를 넣지 않습니다.
  ///
  /// 목록의 행은 `섹션 id/라이선스 id`로 구분하므로, 겹치면 선택과 포커스가 어긋납니다.
  public let id: String
  /// 섹션 머리글로 표시할 제목입니다. 비어 있으면 머리글을 그리지 않습니다.
  public let title: String
  /// 섹션에 속한 항목입니다. `id`는 섹션 안에서 고유해야 합니다.
  public let licenses: [OpenSourceLicense]

  public init(id: String, title: String, licenses: [OpenSourceLicense]) {
    self.id = id
    self.title = title
    self.licenses = licenses
  }
}
