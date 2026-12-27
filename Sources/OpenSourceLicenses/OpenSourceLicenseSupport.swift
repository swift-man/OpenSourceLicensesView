//
//  OpenSourceLicenseSupport.swift
//  OpenSourceLicenses
//

import Foundation

/// 표준 GitHub 저장소 링크만 소유자/저장소로 줄이고 다른 주소는 그대로 표시합니다.
func repositoryDisplayName(_ address: String) -> String {
  guard
    #available(iOS 16, *),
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
/// 한 줄을 `columns`칸으로 어림해 낱말 경계에서 나눕니다. ASCII가 아닌 글자는 두 칸으로 셉니다.
/// 글자는 빠지지 않으며, 긴 줄을 나눈 자리의 공백 한 칸만 단위 경계로 바뀝니다.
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
        let needed = max(1, (openSourceLicenseColumnCount(line) + columns - 1) / columns)
        if rows > 0, rows + needed > maxRows { flush() }
        lines.append(line)
        rows += needed
      }
    }
    flush()
  }
  return units
}

/// 고정폭 글꼴에서 차지하는 칸 수를 어림합니다.
///
/// ASCII는 한 칸, 탭은 네 칸, 그 밖의 글자는 두 칸으로 셉니다. 한글·한자 같은 전각 글자와 탭
/// 들여쓰기를 반영하기 위한 값이며, 악센트가 붙은 로마자처럼 실제로는 한 칸인 글자도 두 칸으로
/// 세어 단위를 조금 더 짧게 나눕니다. 탭은 위치와 관계없이 고정 폭으로 셉니다.
func openSourceLicenseColumnCount(_ text: some StringProtocol) -> Int {
  text.reduce(0) { $0 + openSourceLicenseColumnWidth($1) }
}

/// 글자 하나가 차지하는 칸 수의 어림값입니다.
func openSourceLicenseColumnWidth(_ character: Character) -> Int {
  if character == "\t" { return 4 }
  return character.isASCII ? 1 : 2
}

/// 목록 한 행의 식별자입니다. 섹션이 달라도 같은 라이선스가 겹치지 않도록 섹션 id를 앞에 붙입니다.
func openSourceLicenseRowID(sectionID: String, licenseID: String) -> String {
  "\(sectionID)/\(licenseID)"
}

/// 행 식별자에 해당하는 라이선스를 섹션 목록에서 찾습니다. 없으면 `nil`입니다.
func openSourceLicense(rowID: String, in sections: [OpenSourceLicenseSection]) -> OpenSourceLicense? {
  for section in sections {
    for license in section.licenses
    where openSourceLicenseRowID(sectionID: section.id, licenseID: license.id) == rowID {
      return license
    }
  }
  return nil
}

/// `limit`칸을 넘는 줄을 낱말 경계에서 나눕니다. 공백이 없는 긴 낱말은 `limit`칸에서 자릅니다.
///
/// 줄 앞의 공백과 연속된 공백은 그대로 둡니다. 나눈 자리의 공백 한 칸만 조각 경계가 됩니다.
func openSourceLicenseLinePieces(_ line: String, limit: Int) -> [String] {
  let limit = max(4, limit)
  var pieces: [String] = []
  var rest = Substring(line)
  while openSourceLicenseColumnCount(rest) > limit {
    // `limit`칸 안에 들어가는 가장 긴 앞부분의 끝과, 그 안에서 나눌 수 있는 마지막 공백을 찾습니다.
    var width = 0
    var end = rest.startIndex
    var lastSpace: Substring.Index?
    var sawContent = false
    while end < rest.endIndex {
      let character = rest[end]
      let next = width + openSourceLicenseColumnWidth(character)
      if character == " " {
        // 공백이 `limit`칸 바로 뒤에 오면 그 자리에서 나눌 수 있습니다.
        if sawContent, width <= limit { lastSpace = end }
      } else {
        sawContent = true
      }
      if next > limit { break }
      width = next
      end = rest.index(after: end)
    }
    if let lastSpace {
      pieces.append(String(rest[..<lastSpace]))
      rest = rest[rest.index(after: lastSpace)...]
    } else {
      pieces.append(String(rest[..<end]))
      rest = rest[end...]
    }
  }
  if !rest.isEmpty || pieces.isEmpty { pieces.append(String(rest)) }
  return pieces
}
