import SwiftUI

struct LocationPickerSheet: View {
    let locale: AppLocale
    let initialCoordinates: Coordinates
    let onSelectPreset: (CityPreset) -> Void
    let onApplyCustom: (Coordinates, String) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var latInput: String
    @State private var lonInput: String
    @State private var errorMessage: String?

    private var t: CopyStore { CopyStore.shared }

    init(
        locale: AppLocale,
        initialCoordinates: Coordinates,
        onSelectPreset: @escaping (CityPreset) -> Void,
        onApplyCustom: @escaping (Coordinates, String) -> Void
    ) {
        self.locale = locale
        self.initialCoordinates = initialCoordinates
        self.onSelectPreset = onSelectPreset
        self.onApplyCustom = onApplyCustom
        _latInput = State(initialValue: String(format: "%.4f", initialCoordinates.latitude))
        _lonInput = State(initialValue: String(format: "%.4f", initialCoordinates.longitude))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(t.text("locationPickerSubtitle", locale: locale))
                        .font(.footnote)
                        .foregroundStyle(DesignTokens.Colors.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(alignment: .leading, spacing: 10) {
                        Text(t.text("locationPresetTitle", locale: locale).uppercased())
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(DesignTokens.Colors.inkMuted)

                        ForEach(CityPreset.all) { preset in
                            Button {
                                errorMessage = nil
                                onSelectPreset(preset)
                                dismiss()
                            } label: {
                                HStack {
                                    Text(preset.displayName(for: locale))
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(DesignTokens.Colors.inkPrimary)
                                    Spacer()
                                    Text(String(format: "%.2f, %.2f", preset.latitude, preset.longitude))
                                        .font(.caption)
                                        .foregroundStyle(DesignTokens.Colors.inkMuted)
                                        .monospacedDigit()
                                }
                                .padding(.horizontal, 14)
                                .frame(minHeight: DesignTokens.touchTargetMin)
                                .background(DesignTokens.Colors.surface, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
                                .overlay(
                                    RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                                        .stroke(DesignTokens.Colors.hairline, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Divider()
                        .overlay(DesignTokens.Colors.hairline)

                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            coordinateField(
                                title: t.text("locationCustomLat", locale: locale),
                                placeholder: "60.1699",
                                text: $latInput
                            )
                            coordinateField(
                                title: t.text("locationCustomLon", locale: locale),
                                placeholder: "24.9384",
                                text: $lonInput
                            )
                        }

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(DesignTokens.Colors.statusClosedText)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Button(action: applyCustom) {
                            Text(t.text("locationApplyCustom", locale: locale))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(DesignTokens.Colors.actionPrimaryText)
                                .frame(maxWidth: .infinity, minHeight: DesignTokens.touchTargetMin)
                                .background(DesignTokens.Colors.actionPrimary, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(DesignTokens.Spacing.lg)
            }
            .background(DesignTokens.Colors.groundAlt)
            .navigationTitle(t.text("locationPickerTitle", locale: locale))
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

    private func coordinateField(title: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(DesignTokens.Colors.inkBody)
            TextField(placeholder, text: text)
                .font(.subheadline)
                .foregroundStyle(DesignTokens.Colors.inkPrimary)
                .keyboardType(.decimalPad)
                .monospacedDigit()
                .padding(.horizontal, 12)
                .frame(minHeight: DesignTokens.touchTargetMin)
                .background(DesignTokens.Colors.surface, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                        .stroke(DesignTokens.Colors.hairline, lineWidth: 1)
                )
                .onChange(of: text.wrappedValue) { _, _ in
                    if errorMessage != nil { errorMessage = nil }
                }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func applyCustom() {
        guard let lat = PharmacyRanking.parseCoordinateInput(latInput),
              let lon = PharmacyRanking.parseCoordinateInput(lonInput),
              PharmacyRanking.isValidFinlandCoords(latitude: lat, longitude: lon)
        else {
            errorMessage = t.text("locationInvalidCoords", locale: locale)
            return
        }
        errorMessage = nil
        let label = String(format: "%.4f, %.4f", lat, lon)
        onApplyCustom(Coordinates(latitude: lat, longitude: lon), label)
        dismiss()
    }
}
