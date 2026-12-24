//
//  OpenSourceLicensesTests.swift
//  OpenSourceLicensesTests
//
//  Created by SwiftMan on 8/2/26.
//

import Foundation
import SwiftUI
import XCTest

@testable import OpenSourceLicenses

final class OpenSourceLicensesTests: XCTestCase {
  #if os(macOS)
  /// 같은 화면에서 목록을 비웠다가 다시 채우면 이전 선택 대신 새 첫 항목을 표시합니다.
  @MainActor
  func testRestoresFirstDetailAfterEmptyList() async {
    let first = makeLicense(id: "first")
    let second = makeLicense(id: "second")
    await verifyDetails([
      ([first, second], first),
      ([], nil),
      ([second, first], second)
    ])
  }

  /// 재정렬 뒤 같은 ID의 본문을 갱신해 이전 관찰값만으로 통과하지 않도록 합니다.
  @MainActor
  func testPreservesDetailAfterReorderingLicenses() async {
    let first = makeLicense(id: "first")
    let second = makeLicense(id: "second")
    let updated = makeLicense(id: first.id, text: "Updated license text")
    await verifyDetails([
      ([first, second], first),
      ([second, updated], updated),
      ([second, first], first)
    ])
  }

  /// 가운데로 이동한 선택 항목을 삭제하면 다음 행이 아닌 남은 첫 항목을 표시합니다.
  @MainActor
  func testShowsFirstRemainingDetailAfterRemovingSelectedLicense() async {
    let selected = makeLicense(id: "selected")
    let updated = makeLicense(id: selected.id, text: "Updated selected license")
    let first = makeLicense(id: "first", text: "First remaining license")
    let last = makeLicense(id: "last", text: "Last remaining license")

    await verifyDetails([
      ([selected, first, last], selected),
      ([first, updated, last], updated),
      ([first, last], first)
    ])
  }

  @MainActor
  private func verifyDetails(
    _ steps: [([OpenSourceLicense], OpenSourceLicense?)],
    line: UInt = #line
  ) async {
    _ = NSApplication.shared
    var initial = OpenSourceLicensesView(licenses: [])
    var displayed: OpenSourceLicense?
    var didAppear = false
    initial.onDetailChange = { license in
      displayed = license
      didAppear = true
    }
    let host = NSHostingView(rootView: initial)
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 960, height: 540),
      styleMask: [.titled], backing: .buffered, defer: false
    )
    window.contentView = host
    defer { window.contentView = nil }

    func describe(_ license: OpenSourceLicense?) -> String {
      guard let license else { return "빈 목록" }
      return "\(license.id) (본문: \(license.licenseText))"
    }

    func verify(_ expected: OpenSourceLicense?, step: String) async {
      let deadline = ContinuousClock.now + .seconds(15)
      repeat {
        host.layoutSubtreeIfNeeded()
        if didAppear && displayed == expected { return }
        try? await Task.sleep(for: .milliseconds(20))
      } while ContinuousClock.now < deadline
      let actual = didAppear ? describe(displayed) : "표시 이벤트 없음"
      XCTFail(
        "상세 화면 전환 실패(\(step)): 기대 \(describe(expected)), 실제 \(actual)",
        line: line
      )
    }

    await verify(nil, step: "초기 화면")
    for (index, step) in steps.enumerated() {
      let (licenses, expected) = step
      var view = OpenSourceLicensesView(licenses: licenses)
      view.onDetailChange = initial.onDetailChange
      host.rootView = view
      await verify(expected, step: "\(index + 1)단계")
    }
  }
  #endif

  func testShortensGitHubRepositoryDisplayName() {
    XCTAssertEqual(repositoryDisplayName("https://github.com/org/.github"), "org/.github")
    let name = "swift-man/OpenSourceLicensesView-macos"
    for suffix in ["", "/"] {
      XCTAssertEqual(repositoryDisplayName("https://github.com/" + name + suffix), name)
    }
  }

  func testKeepsOtherDestinationsVisible() {
    for address in [
      "https://gitlab.com/org/project",
      "https://github.com/org",
      "https://GitHub.com/org/project",
      "https://github.com/org/.",
      "https://github.com/org/../",
      "https://github.com/org/..",
      "https://github.com.example.org/org/project",
      "https://github.com/org/project/issues",
      "https://github.com/org/project?tab=readme",
      "http://github.com/org/project"
    ] {
      XCTAssertEqual(repositoryDisplayName(address), address)
    }
  }

  /// 외부 JSON을 공개 모델로 디코딩해 뷰에 주입할 수 있는지 확인합니다.
  func testDecodesExternallyProvidedLicense() throws {
    let data = Data(
      """
      [
        {
          "id": "sample",
          "name": "Sample",
          "version": "1.0.0",
          "repositoryURL": "https://example.com/sample",
          "licenseName": "MIT License",
          "licenseFileName": "LICENSE",
          "licenseText": "Permission is hereby granted."
        }
      ]
      """.utf8
    )

    let licenses = try JSONDecoder().decode([OpenSourceLicense].self, from: data)

    XCTAssertEqual(licenses.count, 1)
    XCTAssertEqual(licenses.first?.id, "sample")
    XCTAssertEqual(licenses.first?.licenseName, "MIT License")
  }

  /// 필수 필드가 빠진 외부 JSON을 잘못된 모델로 받아들이지 않는지 확인합니다.
  func testRejectsIncompleteExternalLicense() {
    let data = Data(
      """
      [
        {
          "id": "sample",
          "name": "Sample"
        }
      ]
      """.utf8
    )

    XCTAssertThrowsError(
      try JSONDecoder().decode([OpenSourceLicense].self, from: data)
    ) { error in
      XCTAssertTrue(error is DecodingError)
    }
  }

  /// 공개 초기화가 모든 표시 필드를 손실 없이 보존하는지 확인합니다.
  func testInitializesPublicLicenseFields() {
    let license = makeLicense(id: "sample")

    XCTAssertEqual(license.id, "sample")
    XCTAssertEqual(license.name, "Sample")
    XCTAssertEqual(license.version, "1.0.0")
    XCTAssertEqual(license.repositoryURL, "https://example.com/sample")
    XCTAssertEqual(license.licenseName, "MIT License")
    XCTAssertEqual(license.licenseFileName, "LICENSE")
    XCTAssertEqual(license.licenseText, "Permission is hereby granted.")
  }

  /// 호스트 앱이 화면의 모든 사용자 문구를 현지화해 주입할 수 있는지 확인합니다.
  func testStoresExternallyProvidedDisplayStrings() {
    let configuration = OpenSourceLicensesConfiguration(
      title: "오픈 소스 라이선스",
      noLicensesTitle: "라이선스 없음",
      noLicensesMessage: "포함된 라이선스가 없습니다.",
      selectLicenseTitle: "라이선스 선택",
      selectLicenseMessage: "목록에서 패키지를 선택하세요."
    )

    XCTAssertEqual(configuration.title, "오픈 소스 라이선스")
    XCTAssertEqual(configuration.noLicensesTitle, "라이선스 없음")
    XCTAssertEqual(configuration.noLicensesMessage, "포함된 라이선스가 없습니다.")
    XCTAssertEqual(configuration.selectLicenseTitle, "라이선스 선택")
    XCTAssertEqual(configuration.selectLicenseMessage, "목록에서 패키지를 선택하세요.")
  }

  /// 기본 설정도 별도 리소스 없이 완전한 영어 문구를 제공하는지 확인합니다.
  func testDefaultDisplayStrings() {
    let configuration = OpenSourceLicensesConfiguration()

    XCTAssertEqual(configuration.title, "Open Source Licenses")
    XCTAssertEqual(configuration.noLicensesTitle, "No Licenses")
    XCTAssertEqual(configuration.noLicensesMessage, "No open source license entries are included.")
    XCTAssertEqual(configuration.selectLicenseTitle, "Select a License")
    XCTAssertEqual(configuration.selectLicenseMessage, "Choose an open source package from the list.")
  }

  /// 목록 갱신 후에도 유효한 기존 선택은 그대로 유지하는지 확인합니다.
  func testPreservesValidSelection() {
    let licenses = [makeLicense(id: "first"), makeLicense(id: "selected")]

    XCTAssertEqual(synchronizedLicenseSelection("selected", with: licenses), "selected")
  }

  /// 없어진 선택은 새 목록의 첫 항목으로 복구하는지 확인합니다.
  func testReplacesStaleSelectionWithFirstLicense() {
    let licenses = [makeLicense(id: "first"), makeLicense(id: "second")]

    XCTAssertEqual(synchronizedLicenseSelection("removed", with: licenses), "first")
    XCTAssertEqual(synchronizedLicenseSelection(nil, with: licenses), "first")
  }

  /// 빈 목록은 유효한 선택을 만들 수 없으므로 `nil`을 반환하는지 확인합니다.
  func testClearsSelectionForEmptyLicenseList() {
    XCTAssertNil(synchronizedLicenseSelection("removed", with: []))
  }

  /// 대소문자와 관계없이 HTTP(S) 저장소 주소만 링크로 허용하는지 확인합니다.
  func testAcceptsHTTPRepositoryURLs() {
    XCTAssertNotNil(openSourceLicenseRepositoryURL(from: "https://example.com/package"))
    XCTAssertNotNil(openSourceLicenseRepositoryURL(from: "HTTP://example.com/package"))
  }

  /// 외부 앱을 열 수 있는 링크는 HTTP(S) 스킴으로 제한하는지 확인합니다.
  func testRejectsUnsupportedRepositoryURLs() {
    XCTAssertNil(openSourceLicenseRepositoryURL(from: "ftp://example.com/package"))
    XCTAssertNil(openSourceLicenseRepositoryURL(from: "example.com/package"))
    XCTAssertNil(openSourceLicenseRepositoryURL(from: "https://exa mple.com"))
    XCTAssertNil(openSourceLicenseRepositoryURL(from: "https://"))
    XCTAssertNil(openSourceLicenseRepositoryURL(from: "https:///package"))
  }

  func testJoinsOnlyNonEmptySummaryParts() {
    XCTAssertEqual(openSourceLicenseSummary(["1.2.0", "MIT", "LICENSE"]), "1.2.0 · MIT · LICENSE")
    XCTAssertEqual(openSourceLicenseSummary(["", " MIT ", "\n"]), "MIT")
    XCTAssertEqual(openSourceLicenseSummary(["", ""]), "")
  }

  func testSplitsLicenseTextIntoParagraphs() {
    let text = "MIT License\r\n\r\nCopyright (c)\n  holder\n\n\n\nPermission is granted.\n"
    XCTAssertEqual(
      openSourceLicenseParagraphs(text),
      ["MIT License", "Copyright (c)\n  holder", "Permission is granted."]
    )
    XCTAssertEqual(openSourceLicenseParagraphs(" \n\n\n"), [])
  }

  /// 공백만 있는 줄과 CR 줄바꿈도 문단 경계로 봅니다.
  func testTreatsWhitespaceOnlyLinesAsParagraphBreaks() {
    XCTAssertEqual(openSourceLicenseParagraphs("first\n \nsecond\n\t\nthird"), ["first", "second", "third"])
    XCTAssertEqual(openSourceLicenseParagraphs("first\r\rsecond"), ["first", "second"])
  }

  /// 줄 수가 한도를 넘는 문단은 줄 경계에서 나누고 줄 순서와 내용을 지킵니다.
  func testSplitsLongParagraphIntoReadingUnits() {
    let lines = (1...30).map { "line \($0)" }
    let units = openSourceLicenseReadingUnits(lines.joined(separator: "\n"), maxRows: 12, columns: 72)
    XCTAssertEqual(units.map { $0.components(separatedBy: "\n").count }, [12, 12, 6])
    XCTAssertEqual(units.joined(separator: "\n"), lines.joined(separator: "\n"))
  }

  /// 짧은 문단은 그대로 두고 문단 경계를 넘어 합치지 않습니다.
  func testKeepsShortParagraphsAsSeparateReadingUnits() {
    XCTAssertEqual(
      openSourceLicenseReadingUnits("MIT License\n\nCopyright\nholder", maxRows: 12, columns: 72),
      ["MIT License", "Copyright\nholder"]
    )
    XCTAssertEqual(openSourceLicenseReadingUnits(" \n"), [])
  }

  /// 줄바꿈 없이 이어진 긴 줄은 화면에서 접히는 줄 수를 어림해 낱말 경계에서 나눕니다.
  func testSplitsUnwrappedLineAtWordBoundaries() {
    let words = Array(repeating: "word", count: 100)
    let units = openSourceLicenseReadingUnits(words.joined(separator: " "), maxRows: 2, columns: 20)
    XCTAssertGreaterThan(units.count, 1)
    XCTAssertTrue(units.allSatisfy { $0.count <= 40 })
    XCTAssertEqual(units.joined(separator: " "), words.joined(separator: " "))
  }

  /// 접혀서 여러 줄이 되는 줄은 그만큼 줄 수로 셉니다.
  func testCountsWrappedRowsWhenGroupingLines() {
    let long = String(repeating: "a", count: 30)
    XCTAssertEqual(
      openSourceLicenseReadingUnits("\(long)\n\(long)\nshort", maxRows: 3, columns: 20),
      [long, "\(long)\nshort"]
    )
  }

  /// 공백이 없는 긴 낱말도 한도 길이로 잘라 빠짐없이 남깁니다.
  func testCutsOversizedWordWithoutLosingCharacters() {
    let word = String(repeating: "x", count: 25)
    XCTAssertEqual(
      openSourceLicenseLinePieces(word, limit: 10),
      [String(repeating: "x", count: 10), String(repeating: "x", count: 10), "xxxxx"]
    )
    XCTAssertEqual(openSourceLicenseLinePieces("short", limit: 10), ["short"])
    XCTAssertEqual(openSourceLicenseLinePieces("", limit: 10), [""])
  }

  /// 줄 앞의 공백과 연속된 공백은 남기고, 나눈 자리의 공백 한 칸만 조각 경계로 바꿉니다.
  func testKeepsLeadingAndRepeatedSpacesWhenSplittingLine() {
    let line = "    alpha beta  gamma delta"
    let pieces = openSourceLicenseLinePieces(line, limit: 12)
    XCTAssertEqual(pieces, ["    alpha", "beta  gamma", "delta"])
    XCTAssertEqual(pieces.joined(separator: " "), line)
    XCTAssertTrue(pieces.allSatisfy { openSourceLicenseColumnCount($0) <= 12 })
  }

  /// 공백뿐인 긴 줄도 글자를 잃지 않고 한도 길이로 자릅니다.
  func testCutsLongRunOfSpacesWithoutLosingCharacters() {
    let pieces = openSourceLicenseLinePieces(String(repeating: " ", count: 25), limit: 10)
    XCTAssertEqual(pieces.map(\.count), [10, 10, 5])
  }

  /// 전각 글자는 두 칸으로 세어 줄 수와 분할 위치를 정합니다.
  func testCountsWideCharactersAsTwoColumns() {
    XCTAssertEqual(openSourceLicenseColumnCount("abc"), 3)
    XCTAssertEqual(openSourceLicenseColumnCount("가나다"), 6)
    let wide = String(repeating: "가", count: 15)
    XCTAssertEqual(
      openSourceLicenseReadingUnits("\(wide)\n\(wide)\nshort", maxRows: 3, columns: 20),
      [wide, "\(wide)\nshort"]
    )
    XCTAssertEqual(
      openSourceLicenseLinePieces(String(repeating: "가", count: 12), limit: 10),
      ["가가가가가", "가가가가가", "가가"]
    )
  }

  /// 공백이 한도 바로 뒤에 오면 그 자리에서 나누고, 이어지는 공백은 다음 조각에 남깁니다.
  func testSplitsAtSpaceRightAfterLimit() {
    XCTAssertEqual(openSourceLicenseLinePieces("abcde fghij", limit: 5), ["abcde", "fghij"])
    let repeated = "abcde  fg hijkl"
    let pieces = openSourceLicenseLinePieces(repeated, limit: 5)
    XCTAssertEqual(pieces, ["abcde", " fg", "hijkl"])
    XCTAssertEqual(pieces.joined(separator: " "), repeated)
  }

  /// 공백 없이 자른 뒤에도 남은 부분의 공백을 잃지 않습니다.
  func testKeepsSpacesAfterCuttingOversizedWord() {
    let line = "abcdefgh  ij"
    let pieces = openSourceLicenseLinePieces(line, limit: 5)
    XCTAssertEqual(pieces, ["abcde", "fgh ", "ij"])
    XCTAssertEqual(pieces.joined(separator: " ").replacingOccurrences(of: "abcde fgh", with: "abcdefgh"), line)
  }

  /// 탭은 네 칸으로 세어 탭 들여쓰기가 많은 줄의 줄 수를 어림합니다.
  func testCountsTabAsFourColumns() {
    XCTAssertEqual(openSourceLicenseColumnCount("\t\tab"), 10)
    let line = String(repeating: "\t", count: 6) + "a"
    XCTAssertEqual(
      openSourceLicenseReadingUnits("\(line)\n\(line)\nx", maxRows: 3, columns: 20),
      [line, "\(line)\nx"]
    )
    let tabs = String(repeating: "\t", count: 6)
    XCTAssertEqual(openSourceLicenseLinePieces(tabs, limit: 8).map(\.count), [2, 2, 2])
  }

  /// 행 식별자로 섹션 목록에서 라이선스를 찾고, 섹션이 다르면 같은 라이선스도 구분합니다.
  func testFindsLicenseByRowID() {
    let first = makeLicense(id: "first")
    let updated = makeLicense(id: "first", text: "Updated text.")
    let sections = [
      OpenSourceLicenseSection(id: "content", title: "Content", licenses: [first]),
      OpenSourceLicenseSection(id: "source", title: "Source", licenses: [updated])
    ]
    XCTAssertEqual(openSourceLicenseRowID(sectionID: "source", licenseID: "first"), "source/first")
    XCTAssertEqual(openSourceLicense(rowID: "content/first", in: sections), first)
    XCTAssertEqual(openSourceLicense(rowID: "source/first", in: sections), updated)
    XCTAssertNil(openSourceLicense(rowID: "source/second", in: sections))
    XCTAssertNil(openSourceLicense(rowID: "source/first", in: []))
  }

  func testStoresSectionFields() {
    let license = makeLicense(id: "first")
    let section = OpenSourceLicenseSection(id: "source", title: "Source Code", licenses: [license])
    XCTAssertEqual(section.id, "source")
    XCTAssertEqual(section.title, "Source Code")
    XCTAssertEqual(section.licenses, [license])
  }
}

private extension OpenSourceLicensesTests {
  /// 선택과 URL 검증 테스트에서 사용할 일관된 라이선스 픽스처를 만듭니다.
  func makeLicense(id: String, text: String = "Permission is hereby granted.") -> OpenSourceLicense {
    OpenSourceLicense(
      id: id,
      name: "Sample",
      version: "1.0.0",
      repositoryURL: "https://example.com/sample",
      licenseName: "MIT License",
      licenseFileName: "LICENSE",
      licenseText: text
    )
  }
}
