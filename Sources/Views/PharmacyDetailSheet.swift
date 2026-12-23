import MapKit
import SwiftUI

struct PharmacyDetailSheet: View {
    let pharmacy: RankedPharmacy
    let locale: AppLocale

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    private var t: CopyStore { CopyStore.shared }

    var body: some View {
        let record = pharmacy.pharmacy
        let address = record.fullAddress
        let hourLines = OpeningHoursEvaluator.formatOpeningHours(record.openingHours, locale: locale)
        let telURL = PharmacyRanking.sanitizeTelURL(record.phone)
        let websiteURL = PharmacyRanking.sanitizeExternalURL(record.website)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    headerCard(record: record)

                    if !address.isEmpty {
                        detailSection(title: t.text("detailAddress", locale: locale)) {
                            Text(address)
                                .font(.body)
                                .foregroundStyle(DesignTokens.Colors.inkPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    detailSection(title: t.text("detailHours", locale: locale)) {
                        VStack(alignment: .leading, spacing: 6) {
                            if hourLines.isEmpty {
                                Text(t.text("detailHoursMissing", locale: locale))
                                    .font(.subheadline)
                                    .foregroundStyle(DesignTokens.Colors.inkMuted)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(12)
                                    .background(DesignTokens.Colors.groundAlt, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
                            } else {
                                VStack(alignment: .leading, spacing: 6) {
                                    ForEach(Array(hourLines.enumerated()), id: \.offset) { _, line in
                                        Text(line)
                                            .font(.subheadline)
                                            .foregroundStyle(DesignTokens.Colors.inkPrimary)
                                            .monospacedDigit()
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(DesignTokens.Colors.groundAlt, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
                            }

                            Text(t.text("detailTimezoneNote", locale: locale))
                                .font(.caption)
                                .foregroundStyle(DesignTokens.Colors.inkMuted)
                        }
                    }

                    if let phone = record.phone, !phone.trimmingCharacters(in: .whitespaces).isEmpty {
                        detailSection(title: t.text("detailPhone", locale: locale)) {
                            Text(phone)
                                .font(.body)
                                .foregroundStyle(DesignTokens.Colors.inkPrimary)
                                .monospacedDigit()
                        }
                    }

                    if let websiteURL {
                        detailSection(title: t.text("detailWebsite", locale: locale)) {
                            Button {
                                openURL(websiteURL)
                            } label: {
                                Text(websiteURL.absoluteString)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(DesignTokens.Colors.langPillActiveText)
                                    .underline()
                                    .multilineTextAlignment(.leading)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    actionsRow(record: record, telURL: telURL)
                }
                .padding(DesignTokens.Spacing.lg)
            }
            .background(DesignTokens.Colors.surface)
            .navigationTitle(t.text("detailTitle", locale: locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t.text("detailClose", locale: locale)) {
                        dismiss()
                    }
                    .foregroundStyle(DesignTokens.Colors.inkPrimary)
                }
            }
        }
    }

    private func headerCard(record: Pharmacy) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(record.name)
                .font(.title2.weight(.bold))
                .foregroundStyle(DesignTokens.Colors.inkPrimary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                StatusBadgeView(status: pharmacy.status, locale: locale)
                Text(PharmacyRanking.formatDistance(pharmacy.distanceKm, locale: locale))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DesignTokens.Colors.inkPrimary)
                    .monospacedDigit()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(DesignTokens.Colors.ground, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.lg)
                .stroke(DesignTokens.Colors.hairline, lineWidth: 1)
        )
    }

    private func detailSection<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(DesignTokens.Colors.inkMuted)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func actionsRow(record: Pharmacy, telURL: URL?) -> some View {
        HStack(spacing: 10) {
            Button {
                let item = MKMapItem(placemark: MKPlacemark(coordinate: record.coordinate))
                item.name = record.name
                item.openInMaps(launchOptions: [
                    MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking,
                ])
            } label: {
                Label(t.text("detailDirections", locale: locale), systemImage: "map.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DesignTokens.Colors.actionPrimaryText)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, minHeight: DesignTokens.touchTargetMin)
                    .background(DesignTokens.Colors.actionPrimary, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
            }
            .buttonStyle(.plain)

            if let telURL {
                Button {
                    openURL(telURL)
                } label: {
                    Label(t.text("detailCall", locale: locale), systemImage: "phone.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(DesignTokens.Colors.inkPrimary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, minHeight: DesignTokens.touchTargetMin)
                        .background(DesignTokens.Colors.surface, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
                        .overlay(
                            RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                                .stroke(DesignTokens.Colors.hairline, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 6)
    }
}
