import SwiftUI

/// Полноэкранные alumni stories — как в макете (фото, заголовок + текст сверху, «Написать» снизу).
struct AlumniStoriesViewer: View {
    @Environment(\.dismiss) private var dismiss

    let stories: [SuccessAdmissionStory]
    @State private var index: Int
    @State private var messageDraft = ""
    @State private var segmentProgress: CGFloat = 0
    @State private var timerGeneration = 0

    private let storyDuration: TimeInterval = 6
    private let tickInterval: TimeInterval = 0.05
    /// Отступ от строки с username до блока с текстом истории.
    private let usernameToStoryTextSpacing: CGFloat = 53

    private var isSingleStory: Bool { stories.count <= 1 }

    init(stories: [SuccessAdmissionStory], startIndex: Int = 0) {
        self.stories = stories
        _index = State(initialValue: min(max(0, startIndex), max(0, stories.count - 1)))
    }

    private var story: SuccessAdmissionStory? {
        guard stories.indices.contains(index) else { return nil }
        return stories[index]
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let story {
                RemoteOrBundledImage(
                    remoteURLString: story.photoUrl,
                    bundledName: story.storyImageResource
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
                .ignoresSafeArea()

                // Лёгкое затемнение сверху под шапку и текст.
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.5),
                        Color.black.opacity(0.2),
                        Color.clear,
                        Color.black.opacity(0.35),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(alignment: .leading, spacing: 0) {
                    topChrome(for: story)
                    storyCopyBlock(story)
                        .padding(.top, usernameToStoryTextSpacing)
                        .padding(.horizontal, 20)
                    Spacer(minLength: 0)
                }
                .safeAreaPadding(.top, 4)
            }

            HStack(spacing: 0) {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { goPrevious() }
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { goNext() }
            }
            .padding(.top, 100)
            .padding(.bottom, 100)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            bottomComposer
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 8)
                .background {
                    LinearGradient(
                        colors: [Color.clear, Color.black.opacity(0.55), Color.black.opacity(0.75)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .ignoresSafeArea(edges: .bottom)
                }
        }
        .statusBarHidden(true)
        .task(id: "\(index)-\(timerGeneration)") {
            await runStoryTimer()
        }
    }

    // MARK: - Chrome

    private func topChrome(for story: SuccessAdmissionStory) -> some View {
        VStack(spacing: 12) {
            progressBars

            HStack(spacing: 10) {
                BundledResourceImage(name: story.avatarResource, contentMode: .fill)
                    .frame(width: 36, height: 36)
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(story.name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("\(story.hoursAgo)ч.")
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(.white.opacity(0.8))
                }

                Spacer()

                HeroGlassIconButton(icon: "xmark", iconColor: .white) {
                    dismiss()
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var progressBars: some View {
        HStack(spacing: 4) {
            if isSingleStory {
                storyProgressSegment(fill: segmentProgress)
                    .frame(maxWidth: .infinity)
            } else {
                ForEach(stories.indices, id: \.self) { i in
                    storyProgressSegment(fill: fillAmount(for: i))
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.horizontal, 12)
        .animation(.linear(duration: tickInterval), value: segmentProgress)
    }

    private func storyProgressSegment(fill: CGFloat) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.35))
                Capsule()
                    .fill(Color.white)
                    .frame(width: max(0, geo.size.width * min(1, fill)))
            }
        }
        .frame(height: 3)
    }

    private func fillAmount(for segmentIndex: Int) -> CGFloat {
        if segmentIndex < index { return 1 }
        if segmentIndex == index { return segmentProgress }
        return 0
    }

    private func storyCopyBlock(_ story: SuccessAdmissionStory) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(story.storyHeadline)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            if !story.storyDetail.isEmpty {
                Text(story.storyDetail)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(.white.opacity(0.95))
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .shadow(color: .black.opacity(0.4), radius: 10, x: 0, y: 2)
    }

    private var bottomComposer: some View {
        HStack(spacing: 12) {
            TextField("Написать....", text: $messageDraft)
                .font(.system(size: 15))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.2))
                .clipShape(Capsule())

            Button(action: {}) {
                Image(systemName: "heart")
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Timer

    @MainActor
    private func runStoryTimer() async {
        segmentProgress = 0
        let steps = max(1, Int(storyDuration / tickInterval))
        let nanos = UInt64(tickInterval * 1_000_000_000)

        for step in 1...steps {
            try? await Task.sleep(nanoseconds: nanos)
            if Task.isCancelled { return }
            segmentProgress = CGFloat(step) / CGFloat(steps)
        }

        if Task.isCancelled { return }
        advanceAfterTimer()
    }

    private func advanceAfterTimer() {
        if index < stories.count - 1 {
            index += 1
        } else {
            dismiss()
        }
    }

    private func goPrevious() {
        segmentProgress = 0
        if index > 0 {
            index -= 1
        } else {
            timerGeneration += 1
        }
    }

    private func goNext() {
        segmentProgress = 0
        if index < stories.count - 1 {
            index += 1
        } else {
            dismiss()
        }
    }
}

#Preview {
    AlumniStoriesViewer(stories: [SuccessAdmissionStory.curated[0]])
}
