import SwiftUI

/// Горизонтальный ряд ВУЗов (круги, как stories на главной).
struct UniversityCatalogCirclesRow: View {
    let universities: [UniversityCatalogItem]
    let selectedId: String?
    var onSelect: (UniversityCatalogItem) -> Void

    private let itemWidth: CGFloat = 76
    private let ringSize: CGFloat = 68

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(NavigatorCopy.universitiesPickerTitle)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)

            if universities.isEmpty {
                Text(NavigatorCopy.universitiesPickerEmpty)
                    .font(.system(size: 14))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(universities) { university in
                            Button {
                                onSelect(university)
                            } label: {
                                circleCell(university, isSelected: selectedId == university.id)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private func circleCell(_ university: UniversityCatalogItem, isSelected: Bool) -> some View {
        VStack(spacing: 8) {
            ZStack {
                UniversityMediaImage(
                    bundledFilename: university.logoImage,
                    remoteURL: university.remoteLogoURL,
                    contentMode: .fill
                )
                .frame(width: ringSize - 6, height: ringSize - 6)
                .clipShape(Circle())
                .padding(3)

                Circle()
                    .strokeBorder(
                        isSelected ? DS.ColorToken.primaryBlue : DS.ColorToken.cardStroke,
                        lineWidth: isSelected ? 3 : 1.5
                    )
                    .frame(width: ringSize, height: ringSize)
            }

            Text(university.name)
                .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? DS.ColorToken.primaryBlue : DS.ColorToken.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.85)
        }
        .frame(width: itemWidth)
    }
}
