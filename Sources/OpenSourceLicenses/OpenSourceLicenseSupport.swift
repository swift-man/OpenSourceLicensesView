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

/// 라이선스 전문을 문단으로 나눕니다.
///
/// 비어 있거나 공백만 있는 줄이 문단 경계입니다. 줄바꿈은 문단 안에 그대로 둡니다.
func openSourceLicenseParagraphs(_ text: String) -> [String] {
  let normalized = text
    .replacingOccurrences(of: "\r\n", with: "\n")
    .replacingOccurrences(of: "\r", with: "\n")
  var paragraphs: [String] = []
  var current: [Substring] = []
  func flush() {
    guard !current.isEmpty else { return }
    paragraphs.append(current.joined(separator: "\n"))
    current.removeAll()
  }
  for line in normalized.split(separator: "\n", omittingEmptySubsequences: false) {
    if line.allSatisfy(\.isWhitespace) {
      flush()
    } else {
      current.append(line)
    }
  }
  flush()
  return paragraphs
}

/// 라이선스 전문을 한 번에 읽을 단위로 나눕니다.
///
/// tvOS 전문 화면은 단위마다 포커스를 옮기며 스크롤하므로, 단위 하나가 화면보다 길면 그 아래를
/// 읽을 수 없습니다. 문단이 `maxRows`줄을 넘으면 줄 경계에서 나누고, 줄바꿈 없이 이어진 긴 줄은
/// 한 줄을 `columns`자로 어림해 낱말 경계에서 나눕니다. 글자는 빠지거나 바뀌지 않습니다.
func openSourceLicenseReadingUnits(
  _ text: String,
  maxRows: Int = 12,
  columns: Int = 72
) -> [String] {
  let maxRows = max(1, maxRows)
  let columns = max(1, columns)
  var units: [String] = []
  for paragraph in openSourceLicenseParagraphs(text) {
    var lines: [String] = []
    var rows = 0
    func flush() {
      guard !lines.isEmpty else { return }
      units.append(lines.joined(separator: "\n"))
      lines.removeAll()
      rows = 0
    }
    for rawLine in paragraph.components(separatedBy: "\n") {
      for line in openSourceLicenseLinePieces(rawLine, limit: maxRows * columns) {
        let needed = max(1, (line.count + columns - 1) / columns)
        if rows > 0, rows + needed > maxRows { flush() }
        lines.append(line)
        rows += needed
      }
    }
    flush()
  }
  return units
}

/// `limit`자를 넘는 줄을 낱말 경계에서 나눕니다. 공백이 없는 긴 낱말은 `limit`자마다 자릅니다.
func openSourceLicenseLinePieces(_ line: String, limit: Int) -> [String] {
  let limit = max(1, limit)
  guard line.count > limit else { return [line] }
  var pieces: [String] = []
  var current = ""
  for word in line.split(separator: " ", omittingEmptySubsequences: false) {
    var word = String(word)
    if !current.isEmpty, current.count + 1 + word.count > limit {
      pieces.append(current)
      current = ""
    }
    while word.count > limit {
      pieces.append(String(word.prefix(limit)))
      word = String(word.dropFirst(limit))
    }
    current = current.isEmpty ? word : current + " " + word
  }
  if !current.isEmpty { pieces.append(current) }
  return pieces
}
