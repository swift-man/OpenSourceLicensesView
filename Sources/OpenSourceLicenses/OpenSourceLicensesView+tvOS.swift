//
//  OpenSourceLicensesView+tvOS.swift
//  OpenSourceLicenses
//

#if os(tvOS)
import Foundation
import SwiftUI

/// 섹션으로 묶은 라이선스 목록을 보여주고, 항목을 고르면 전문 화면으로 들어갑니다.
///
/// 배경은 그리지 않습니다. 호스트 앱이 뒤에 깔 화면을 정합니다. 글자는 흰색이므로 어두운 배경 위에
/// 올려야 합니다.
/// 리모컨의 뒤로 버튼은 전문 화면에서는 목록으로, 목록에서는 `onDismiss`로 이어집니다.
/// 전문 화면이 열린 동안 목록이 바뀌면 열린 항목을 새 내용으로 바꾸고, 그 항목이 빠졌으면 목록으로
/// 돌아갑니다.
public struct OpenSourceLicensesView: View {
  private let sections: [OpenSourceLicenseSection]
  private let configuration: OpenSourceLicensesConfiguration
  private let onDismiss: () -> Void

  /// 전문 화면에 띄운 항목입니다. 없으면 목록을 보여줍니다.
  @State private var opened: Opened?
  /// 목록으로 돌아왔을 때 포커스를 되돌릴 항목입니다.
  @State private var lastOpenedID: String?
  @FocusState private var focusedID: String?

  public init(
    sections: [OpenSourceLicenseSection],
    configuration: OpenSourceLicensesConfiguration = .init(),
    onDismiss: @escaping () -> Void
  ) {
    self.sections = sections.filter { !$0.licenses.isEmpty }
    self.configuration = configuration
    self.onDismiss = onDismiss
  }

  /// 섹션 구분 없이 한 목록으로 보여줍니다.
  public init(
    licenses: [OpenSourceLicense],
    configuration: OpenSourceLicensesConfiguration = .init(),
    onDismiss: @escaping () -> Void
  ) {
    self.init(
      sections: [OpenSourceLicenseSection(id: "licenses", title: "", licenses: licenses)],
      configuration: configuration,
      onDismiss: onDismiss
    )
  }

  public var body: some View {
    ZStack {
      // 목록은 전문 화면 아래에 그대로 둡니다. 스크롤 위치와 화면 밖 행이 남아 있어야
      // 돌아왔을 때 열었던 행으로 포커스를 되돌릴 수 있습니다.
      list
        .opacity(opened == nil ? 1 : 0)
        .disabled(opened != nil)
        .accessibilityHidden(opened != nil)
      if let opened {
        OpenSourceLicenseDetailView(license: opened.license, units: opened.units)
      }
    }
    .frame(maxWidth: Layout.contentWidth)
    .padding(.vertical, Layout.verticalInset)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .onExitCommand(perform: goBack)
    .onChange(of: sections) { _, sections in
      synchronizeOpened(with: sections)
    }
  }
}

private extension OpenSourceLicensesView {
  struct Entry: Identifiable, Equatable {
    let id: String
    let license: OpenSourceLicense
  }

  /// 전문 화면에 띄운 항목과, 여는 시점에 한 번 나눠 둔 전문입니다.
  ///
  /// 화면은 호스트 앱이 다시 그릴 때마다 새로 만들어지므로, 나눈 결과를 상태에 보관해 긴 전문을
  /// 반복해서 나누지 않습니다.
  struct Opened: Equatable {
    let id: String
    let license: OpenSourceLicense
    let units: [String]

    init(id: String, license: OpenSourceLicense) {
      self.id = id
      self.license = license
      units = openSourceLicenseReadingUnits(license.licenseText)
    }
  }

  enum Layout {
    static let contentWidth: CGFloat = 1_240
    static let verticalInset: CGFloat = 70
    /// 포커스된 행이 커질 때 잘리지 않도록 스크롤 영역 안쪽에 두는 여백입니다.
    static let focusInset: CGFloat = 30
  }

  func entries(in section: OpenSourceLicenseSection) -> [Entry] {
    section.licenses.map {
      Entry(id: openSourceLicenseRowID(sectionID: section.id, licenseID: $0.id), license: $0)
    }
  }

  /// 전문 화면이 열린 동안 목록이 바뀌면 열린 항목을 새 목록에 맞춥니다.
  func synchronizeOpened(with sections: [OpenSourceLicenseSection]) {
    guard let opened else { return }
    guard let license = openSourceLicense(rowID: opened.id, in: sections) else {
      // 열었던 항목이 빠졌으면 되돌아갈 행도 없으므로 목록으로 돌아갑니다.
      self.opened = nil
      lastOpenedID = nil
      return
    }
    if license != opened.license {
      self.opened = Opened(id: opened.id, license: license)
    }
  }

  func goBack() {
    guard opened != nil else {
      onDismiss()
      return
    }
    opened = nil
    let target = lastOpenedID
    Task { @MainActor in
      await Task.yield()
      focusedID = target
    }
  }

  var list: some View {
    VStack(alignment: .leading, spacing: 26) {
      Text(configuration.title)
        .font(.system(size: 48, weight: .semibold))
        .padding(.horizontal, Layout.focusInset)
        .accessibilityAddTraits(.isHeader)
        .accessibilityHidden(opened != nil)

      // 초기화에서 라이선스가 없는 섹션을 걸러내므로, 섹션이 없으면 고를 행도 없습니다.
      if sections.isEmpty {
        // 고를 행이 없어도 포커스를 받을 곳을 하나 둡니다. 포커스가 화면 안에 없으면
        // 뒤로 버튼이 `onExitCommand`까지 오지 않습니다.
        VStack(alignment: .leading, spacing: 10) {
          Text(configuration.noLicensesTitle).font(.system(size: 30, weight: .semibold))
          Text(configuration.noLicensesMessage).font(.system(size: 26)).foregroundStyle(.secondary)
        }
        .padding(.horizontal, Layout.focusInset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .focusable()
        .frame(maxHeight: .infinity, alignment: .top)
      } else {
        ScrollView {
          LazyVStack(alignment: .leading, spacing: 12) {
            ForEach(sections) { section in
              if !section.title.isEmpty {
                Text(section.title)
                  .font(.system(size: 28, weight: .semibold))
                  .foregroundStyle(.secondary)
                  .padding(.top, 22)
                  .padding(.bottom, 4)
                  .accessibilityAddTraits(.isHeader)
              }
              ForEach(entries(in: section)) { entry in
                Button {
                  lastOpenedID = entry.id
                  opened = Opened(id: entry.id, license: entry.license)
                } label: {
                  OpenSourceLicenseRowLabel(license: entry.license)
                }
                .buttonStyle(OpenSourceLicenseRowStyle())
                .focused($focusedID, equals: entry.id)
              }
            }
          }
          .padding(.horizontal, Layout.focusInset)
          .padding(.vertical, 16)
        }
      }
    }
    .foregroundStyle(.white)
  }
}

/// 목록 한 줄: 이름, 그 아래 버전과 라이선스 종류.
private struct OpenSourceLicenseRowLabel: View {
  let license: OpenSourceLicense
  @Environment(\.isFocused) private var isFocused

  var body: some View {
    HStack(spacing: 24) {
      VStack(alignment: .leading, spacing: 6) {
        Text(license.name)
          .font(.system(size: 30, weight: .semibold))
        let summary = openSourceLicenseSummary([license.version, license.licenseName])
        if !summary.isEmpty {
          Text(summary)
            .font(.system(size: 23))
            .opacity(0.7)
        }
      }
      Spacer(minLength: 0)
      Image(systemName: "chevron.right")
        .font(.system(size: 24, weight: .semibold))
        .opacity(0.6)
    }
    .lineLimit(1)
    .foregroundStyle(isFocused ? Color.black : .white)
    .padding(.horizontal, 30)
    .padding(.vertical, 18)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      isFocused ? Color.white : Color.white.opacity(0.10),
      in: RoundedRectangle(cornerRadius: 18, style: .continuous)
    )
  }
}

private struct OpenSourceLicenseRowStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    OpenSourceLicenseRowBody(configuration: configuration)
  }
}

private struct OpenSourceLicenseRowBody: View {
  let configuration: ButtonStyle.Configuration
  @Environment(\.isFocused) private var isFocused

  var body: some View {
    configuration.label
      .scaleEffect(configuration.isPressed ? 1.0 : (isFocused ? 1.025 : 1))
      .animation(.easeOut(duration: 0.15), value: isFocused)
  }
}

/// 고른 항목의 출처와 라이선스 전문입니다.
///
/// 전문은 화면보다 짧은 단위로 나뉘어 단위마다 포커스를 받습니다. 리모컨으로 아래로 넘기면
/// 포커스가 다음 단위로 옮겨가며 화면이 따라 내려갑니다.
private struct OpenSourceLicenseDetailView: View {
  let license: OpenSourceLicense
  /// 전문을 나눈 읽기 단위입니다. 항목을 여는 쪽에서 한 번 나눠 넘깁니다.
  let units: [String]

  var body: some View {
    VStack(alignment: .leading, spacing: 20) {
      VStack(alignment: .leading, spacing: 10) {
        Text(license.name)
          .font(.system(size: 48, weight: .semibold))
          .accessibilityAddTraits(.isHeader)
        let summary = openSourceLicenseSummary([license.version, license.licenseName, license.licenseFileName])
        if !summary.isEmpty {
          Text(summary).font(.system(size: 26)).foregroundStyle(.secondary)
        }
        if !license.repositoryURL.isEmpty {
          Text(repositoryDisplayName(license.repositoryURL))
            .font(.system(size: 24))
            .foregroundStyle(.secondary)
        }
      }
      .lineLimit(1)
      .padding(.horizontal, 30)
      // 전문이 비어 있으면 읽기 단위가 없으므로 머리말이 포커스를 받아 뒤로 버튼이 동작하게 합니다.
      .focusable(units.isEmpty)

      ScrollView {
        LazyVStack(alignment: .leading, spacing: 4) {
          ForEach(Array(units.enumerated()), id: \.offset) { unit in
            OpenSourceLicenseParagraph(text: unit.element)
          }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 12)
      }
    }
    .foregroundStyle(.white)
  }
}

private struct OpenSourceLicenseParagraph: View {
  let text: String
  @FocusState private var isFocused: Bool

  var body: some View {
    Text(text)
      .font(.system(size: 23, design: .monospaced))
      .lineSpacing(5)
      .foregroundStyle(.white.opacity(isFocused ? 1 : 0.78))
      .padding(.horizontal, 24)
      .padding(.vertical, 12)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(
        Color.white.opacity(isFocused ? 0.10 : 0),
        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
      )
      .focusable()
      .focused($isFocused)
  }
}
#endif
