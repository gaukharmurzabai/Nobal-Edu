import SwiftUI

struct PasscodeDotsView: View {
    let count: Int
    let filled: Int

    var body: some View {
        HStack(spacing: 14) {
            ForEach(0..<count, id: \.self) { idx in
                Group {
                    if idx < filled {
                        Circle()
                            .fill(DS.ColorToken.primaryBlue)
                    } else {
                        Circle()
                            .strokeBorder(DS.ColorToken.primaryBlue, lineWidth: 2)
                    }
                }
                .frame(width: 14, height: 14)
            }
        }
        .animation(.easeInOut(duration: 0.15), value: filled)
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.vertical, 8)
    }
}

struct PasscodeKeypadView: View {
    let onDigit: (Int) -> Void
    let onDelete: () -> Void

    private let columns: [GridItem] = Array(repeating: GridItem(.flexible(), spacing: 22), count: 3)
    private let keySize: CGFloat = 68

    var body: some View {
        LazyVGrid(columns: columns, spacing: 22) {
            ForEach(1...9, id: \.self) { n in
                key("\(n)") { onDigit(n) }
            }
            Color.clear.frame(height: keySize)
            key("0") { onDigit(0) }
            key(Image(systemName: "chevron.left")) { onDelete() }
        }
        .padding(.horizontal, 28)
    }

    @ViewBuilder
    private func key(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 22, weight: .regular))
                .foregroundColor(.black.opacity(0.8))
                .frame(width: keySize, height: keySize)
                .background(DS.ColorToken.keypadFill)
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func key(_ image: Image, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            image
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(.black.opacity(0.8))
                .frame(width: keySize, height: keySize)
                .background(DS.ColorToken.keypadFill)
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}
