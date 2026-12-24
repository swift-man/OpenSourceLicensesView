//
//  OpenSourceLicenseSupport.swift
//  OpenSourceLicenses
//

import Foundation

/// 표준 GitHub 저장소 링크만 소유자/저장소로 줄이고 다른 주소는 그대로 표시합니다.
func repositoryDisplayName(_ address: String) -> String {
  guard
    let match = address.wholeMatch(of: #/https://github\.com/([A-Za-z0-9-]+)/([A-Za-z0-9_.-]+)/?/#),
    match.2 != ".",
    match.2 != ".."
  else {
    return address
  }
  return "\(match.1)/\(match.2)"
}

/// 기존 선택이 유효하면 유지하고, 아니면 새 목록의 첫 항목을 선택합니다.
func synchronizedLicenseSelection(
  _ selection: OpenSourceLicense.ID?,
  with licenses: [OpenSourceLicense]
) -> OpenSourceLicense.ID? {
  guard
    let selection,
    licenses.contains(where: { $0.id == selection })
  else {
    return licenses.first?.id
  }
  return selection
}

/// HTTP(S) 스킴과 호스트를 모두 갖춘 저장소 주소인지 검증합니다.
func openSourceLicenseRepositoryURL(from value: String) -> URL? {
  guard
    let url = URL(string: value),
    let scheme = url.scheme?.lowercased(),
    scheme == "https" || scheme == "http",
    let host = url.host,
    !host.isEmpty
  else {
    return nil
  }
  return url
}

/// 버전과 라이선스 이름처럼 비어 있을 수 있는 값을 가운뎃점으로 잇습니다.
func openSourceLicenseSummary(_ parts: [String]) -> String {
  parts
    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
    .filter { !$0.isEmpty }
    .joined(separator: " · ")
}

/// 라이선스 전문을 빈 줄 기준 문단으로 나눕니다. 줄바꿈은 문단 안에 그대로 둡니다.
func openSourceLicenseParagraphs(_ text: String) -> [String] {
  text
    .replacingOccurrences(of: "\r\n", with: "\n")
    .components(separatedBy: "\n\n")
    .map { $0.trimmingCharacters(in: .newlines) }
    .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
}
