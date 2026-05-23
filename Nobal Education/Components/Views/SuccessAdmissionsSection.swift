import SwiftUI

struct SuccessAdmissionsSection: View {
    let stories: [MainAlumniStory]

    private let itemWidth: CGFloat = 70
    private let itemSpacing: CGFloat = 16

    @State private var presentation: StoriesPresentation?

    /// Главная: әрқашан 5 локальных историй (как в макете). API — в «Все истории».
    private var rowItems: [SuccessAdmissionStory] {
        SuccessAdmissionStory.curated
    }

    private var allStoriesForViewer: [SuccessAdmissionStory] {
        let merged = SuccessAdmissionStory.merged(with: stories)
        return merged.isEmpty ? SuccessAdmissionStory.curated : merged
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Успешные поступления")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(DS.ColorToken.textPrimary)
                Spacer()
                Button("Все истории") {
                    presentation = .all
                }
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(DS.ColorToken.primaryBlue)
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: itemSpacing) {
                    ForEach(rowItems) { item in
                        Button {
                            presentation = .one(item)
                        } label: {
                            storyAvatar(item)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .scrollClipDisabled(false)
        }
        .fullScreenCover(item: $presentation) { mode in
            switch mode {
            case .one(let story):
                AlumniStoriesViewer(stories: [story])
            case .all:
                AlumniStoriesViewer(stories: allStoriesForViewer, startIndex: 0)
            }
        }
    }

    private enum StoriesPresentation: Identifiable {
        case one(SuccessAdmissionStory)
        case all

        var id: String {
            switch self {
            case .one(let story): "one-\(story.id)"
            case .all: "all"
            }
        }
    }

    private func storyAvatar(_ item: SuccessAdmissionStory) -> some View {
        VStack(spacing: 10) {
            RemoteOrBundledImage(
                remoteURLString: item.photoUrl,
                bundledName: item.avatarResource,
                contentMode: .fill
            )
                .frame(width: 64, height: 64)
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .strokeBorder(SuccessAdmissionStyle.storyRing, lineWidth: 2.5)
                )
                .padding(2)

            Text(item.name)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(DS.ColorToken.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .frame(width: itemWidth)
    }
}

#Preview {
    SuccessAdmissionsSection(stories: [])
        .padding(.horizontal, 20)
}
