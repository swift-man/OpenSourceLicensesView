//
//  OpenSourceLicenseSection.swift
//  OpenSourceLicenses
//

import Foundation

/// 목록에서 제목 아래 함께 묶어 보여줄 라이선스 묶음입니다. (예: 컨텐츠, 소스코드)
public struct OpenSourceLicenseSection: Hashable, Identifiable, Sendable {
  /// 섹션을 구분하는 고유 식별자입니다.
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
