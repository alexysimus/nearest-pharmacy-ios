import SwiftUI

struct StatusBadgeView: View {
    let status: PharmacyStatus
    let locale: AppLocale

    var body: some View {
        let colors = DesignTokens.statusColors(for: status)
        HStack(spacing: 6) {
            Circle()
                .fill(colors.dot)
                .frame(width: 7, height: 7)
                .accessibilityHidden(true)
            Text(CopyStore.shared.text(status.copyKey, locale: locale))
                .font(.caption.weight(.medium))
                .foregroundStyle(colors.text)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(colors.background, in: Capsule())
        .overlay {
            if let border = colors.border {
                Capsule()
                    .stroke(border, lineWidth: 1)
            }
        }
    }
}
