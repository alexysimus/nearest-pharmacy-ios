import SwiftUI

struct PharmacySheetContent: View {
    let locale: AppLocale
    let locationSource: ActiveLocationSource
    let locationPermissionState: LocationPermissionState
    let activeLocationName: String
    @Binding var searchQuery: String
    @Binding var openNowOnly: Bool
    let filteredItems: [RankedPharmacy]
    let visibleCount: Int
    let selectedID: String?
    let isExpanded: Bool
    let onSelectLocale: (AppLocale) -> Void
    let onToggleSheetHeight: () -> Void
    let onRequestLocation: () -> Void
    let onOpenLocationPicker: () -> Void
    let onSelectPharmacy: (RankedPharmacy) -> Void
    let onOpenDetail: (RankedPharmacy) -> Void
    let onShowMore: () -> Void
    let onResetOpenNow: () -> Void
    let onClearSearch: () -> Void

    private var t: CopyStore { CopyStore.shared }

    var body: some View {
        VStack(spacing: 0) {
            headerSection
                .background(ambientHeaderBackground)

            Divider()
                .overlay(DesignTokens.Colors.hairline)

            ScrollView {
                LazyVStack(spacing: 10) {
                    locationBanner
                    controlsRow
                    if filteredItems.isEmpty {
                        emptyStateCard
                    } else {
                        pharmacyList
                    }
                    footerSection
                }
                .padding(.horizontal, DesignTokens.Spacing.lg)
                .padding(.top, DesignTokens.Spacing.md)
                .padding(.bottom, DesignTokens.Spacing.xl)
            }
            .background(DesignTokens.Colors.groundAlt)
        }
        .background(DesignTokens.Colors.ground)
    }

    private var ambientHeaderBackground: some View {
        ZStack {
            LinearGradient(
                colors: [DesignTokens.Colors.ground, DesignTokens.Colors.surface],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [DesignTokens.Colors.glowPeach.opacity(0.42), .clear],
                center: UnitPoint(x: 0.08, y: 0.0),
                startRadius: 10,
                endRadius: 210
            )
            RadialGradient(
                colors: [DesignTokens.Colors.glowSky.opacity(0.46), .clear],
                center: UnitPoint(x: 0.94, y: 0.05),
                startRadius: 10,
                endRadius: 220
            )
        }
    }

    private var headerSection: some View {
        VStack(spacing: 6) {
            Button(action: onToggleSheetHeight) {
                Capsule()
                    .fill(DesignTokens.Colors.inkMuted.opacity(0.35))
                    .frame(width: 40, height: 5)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(t.text("sheetHandleLabel", locale: locale))

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(t.text("appTitle", locale: locale))
                        .font(.title3.weight(.bold))
                        .foregroundStyle(DesignTokens.Colors.inkPrimary)
                        .lineLimit(1)
                    Text(t.text("appSubtitle", locale: locale))
                        .font(.caption)
                        .foregroundStyle(DesignTokens.Colors.inkMuted)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                languageSwitcher
            }
            .padding(.horizontal, DesignTokens.Spacing.lg)
            .padding(.bottom, DesignTokens.Spacing.md)
        }
    }

    private var languageSwitcher: some View {
        HStack(spacing: 2) {
            ForEach(AppLocale.allCases) { option in
                let isActive = option == locale
                Button {
                    onSelectLocale(option)
                } label: {
                    Text(option.shortLabel)
                        .font(.caption.weight(isActive ? .bold : .medium))
                        .foregroundStyle(
                            isActive
                                ? DesignTokens.Colors.langPillActiveText
                                : DesignTokens.Colors.inkMuted
                        )
                        .lineLimit(1)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 34)
                        .background(
                            isActive ? DesignTokens.Colors.langPillActiveBg : Color.clear,
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.accessibilityName)
                .accessibilityAddTraits(isActive ? .isSelected : [])
            }
        }
        .padding(3)
        .background(DesignTokens.Colors.surface.opacity(0.9), in: Capsule())
        .overlay(
            Capsule()
                .stroke(DesignTokens.Colors.hairline, lineWidth: 1)
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel(t.text("languageLabel", locale: locale))
    }

    private var locationBanner: some View {
        let bannerText: String = {
            switch locationPermissionState {
            case .denied:
                return t.text("locationDeniedBanner", locale: locale, params: ["city": activeLocationName])
            case .unavailable:
                return t.text("locationErrorBanner", locale: locale, params: ["city": activeLocationName])
            case .granted:
                if case .gps = locationSource {
                    return t.text("locationUsingGps", locale: locale)
                }
                return t.text("locationManualLabel", locale: locale, params: ["city": activeLocationName])
            case .notRequested, .locating:
                switch locationSource {
                case .defaultPreset:
                    return t.text("locationDefaultBanner", locale: locale)
                case .gps:
                    return t.text("locationUsingGps", locale: locale)
                case .preset, .custom:
                    return t.text("locationManualLabel", locale: locale, params: ["city": activeLocationName])
                }
            }
        }()

        let isLocating = locationPermissionState == .locating
        let isUsingGps: Bool = {
            if case .gps = locationSource { return true }
            return false
        }()

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: isUsingGps ? "location.fill" : "mappin.and.ellipse")
                    .font(.subheadline)
                    .foregroundStyle(
                        isUsingGps ? DesignTokens.Colors.statusOpenText : DesignTokens.Colors.inkMuted
                    )
                    .padding(.top, 1)
                Text(bannerText)
                    .font(.footnote)
                    .foregroundStyle(DesignTokens.Colors.inkBody)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
                Button(action: onRequestLocation) {
                    HStack(spacing: 6) {
                        if isLocating {
                            ProgressView()
                                .controlSize(.small)
                                .tint(DesignTokens.Colors.actionPrimaryText)
                        } else {
                            Image(systemName: "location")
                                .font(.caption.weight(.semibold))
                        }
                        Text(
                            t.text(
                                isLocating ? "locationLocating" : "locationUseGps",
                                locale: locale
                            )
                        )
                        .font(.footnote.weight(.semibold))
                        .lineLimit(1)
                    }
                    .foregroundStyle(DesignTokens.Colors.actionPrimaryText)
                    .padding(.horizontal, 14)
                    .frame(minHeight: DesignTokens.touchTargetMin)
                    .background(DesignTokens.Colors.actionPrimary, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
                }
                .buttonStyle(.plain)
                .disabled(isLocating)

                Button(action: onOpenLocationPicker) {
                    Text(t.text("locationChange", locale: locale))
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(DesignTokens.Colors.inkPrimary)
                        .lineLimit(1)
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
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignTokens.Spacing.md)
        .background(DesignTokens.Colors.surface, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.lg)
                .stroke(DesignTokens.Colors.hairline, lineWidth: 1)
        )
    }

    private var controlsRow: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(DesignTokens.Colors.inkMuted)
                    .accessibilityHidden(true)

                TextField(
                    t.text("searchPlaceholder", locale: locale),
                    text: $searchQuery
                )
                .font(.subheadline)
                .foregroundStyle(DesignTokens.Colors.inkPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)

                if !searchQuery.isEmpty {
                    Button(action: onClearSearch) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(DesignTokens.Colors.inkMuted)
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(t.text("searchClear", locale: locale))
                }
            }
            .padding(.horizontal, 12)
            .frame(minHeight: DesignTokens.touchTargetMin)
            .background(DesignTokens.Colors.surface, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                    .stroke(DesignTokens.Colors.hairline, lineWidth: 1)
            )

            HStack(spacing: 10) {
                Button {
                    openNowOnly.toggle()
                } label: {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(openNowOnly ? DesignTokens.Colors.statusOpenDot : DesignTokens.Colors.inkMuted.opacity(0.4))
                            .frame(width: 8, height: 8)
                        Text(t.text("openNowOnly", locale: locale))
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                    }
                    .foregroundStyle(
                        openNowOnly
                            ? DesignTokens.Colors.statusOpenText
                            : DesignTokens.Colors.inkPrimary
                    )
                    .padding(.horizontal, 14)
                    .frame(minHeight: DesignTokens.touchTargetMin)
                    .background(
                        openNowOnly
                            ? DesignTokens.Colors.statusOpenBg
                            : DesignTokens.Colors.surface,
                        in: Capsule()
                    )
                    .overlay(
                        Capsule()
                            .stroke(
                                openNowOnly
                                    ? DesignTokens.Colors.statusOpenDot.opacity(0.5)
                                    : DesignTokens.Colors.hairline,
                                lineWidth: 1
                            )
                    )
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(openNowOnly ? .isSelected : [])

                Spacer()

                Text(resultsCountText)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(DesignTokens.Colors.inkMuted)
                    .monospacedDigit()
            }
        }
    }

    private var resultsCountText: String {
        let count = filteredItems.count
        let key = count == 1 ? "resultsCountSingle" : "resultsCount"
        return t.text(key, locale: locale, params: ["count": String(count)])
    }

    private var pharmacyList: some View {
        let visibleItems = Array(filteredItems.prefix(visibleCount))
        let remaining = filteredItems.count - visibleItems.count

        return VStack(spacing: 10) {
            ForEach(visibleItems) { item in
                pharmacyCard(item)
            }

            if remaining > 0 {
                Button(action: onShowMore) {
                    Text(
                        t.text(
                            "showMore",
                            locale: locale,
                            params: ["count": String(min(remaining, 10))]
                        )
                    )
                    .font(.subheadline.weight(.medium))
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
    }

    private func pharmacyCard(_ item: RankedPharmacy) -> some View {
        let isSelected = item.id == selectedID
        let address = item.pharmacy.fullAddress

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(item.pharmacy.name)
                    .font(.headline)
                    .foregroundStyle(DesignTokens.Colors.inkPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)

                Text(PharmacyRanking.formatDistance(item.distanceKm, locale: locale))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DesignTokens.Colors.inkPrimary)
                    .monospacedDigit()
            }

            if !address.isEmpty {
                Text(address)
                    .font(.footnote)
                    .foregroundStyle(DesignTokens.Colors.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
                StatusBadgeView(status: item.status, locale: locale)
                Spacer()
                Button {
                    onOpenDetail(item)
                } label: {
                    Text(t.text("detailsButton", locale: locale))
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(DesignTokens.Colors.langPillActiveText)
                        .lineLimit(1)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .background(DesignTokens.Colors.surface, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.sm))
                        .overlay(
                            RoundedRectangle(cornerRadius: DesignTokens.Radius.sm)
                                .stroke(DesignTokens.Colors.hairline, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            isSelected ? DesignTokens.Colors.selectedCardBg : DesignTokens.Colors.surface,
            in: RoundedRectangle(cornerRadius: DesignTokens.Radius.lg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.lg)
                .stroke(
                    isSelected ? DesignTokens.Colors.statusOpenDot : DesignTokens.Colors.hairline,
                    lineWidth: isSelected ? 1.5 : 1
                )
        )
        .shadow(color: DesignTokens.Colors.inkPrimary.opacity(0.03), radius: 6, y: 2)
        .contentShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.lg))
        .onTapGesture {
            onSelectPharmacy(item)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var emptyStateCard: some View {
        let trimmedQuery = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)

        return VStack(spacing: 8) {
            if openNowOnly && trimmedQuery.isEmpty {
                Text(t.text("emptyOpenNowTitle", locale: locale))
                    .font(.headline)
                    .foregroundStyle(DesignTokens.Colors.inkPrimary)
                    .multilineTextAlignment(.center)
                Text(t.text("emptyOpenNowBody", locale: locale))
                    .font(.footnote)
                    .foregroundStyle(DesignTokens.Colors.inkBody)
                    .multilineTextAlignment(.center)
                Button(action: onResetOpenNow) {
                    Text(t.text("showAll", locale: locale))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(DesignTokens.Colors.actionPrimaryText)
                        .padding(.horizontal, 18)
                        .frame(minHeight: DesignTokens.touchTargetMin)
                        .background(DesignTokens.Colors.actionPrimary, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
                }
                .buttonStyle(.plain)
                .padding(.top, 6)
            } else if !trimmedQuery.isEmpty {
                Text(t.text("emptySearchTitle", locale: locale, params: ["query": trimmedQuery]))
                    .font(.headline)
                    .foregroundStyle(DesignTokens.Colors.inkPrimary)
                    .multilineTextAlignment(.center)
                Text(t.text("emptySearchBody", locale: locale))
                    .font(.footnote)
                    .foregroundStyle(DesignTokens.Colors.inkBody)
                    .multilineTextAlignment(.center)
                HStack(spacing: 8) {
                    Button(action: onClearSearch) {
                        Text(t.text("searchClear", locale: locale))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(DesignTokens.Colors.actionPrimaryText)
                            .padding(.horizontal, 16)
                            .frame(minHeight: DesignTokens.touchTargetMin)
                            .background(DesignTokens.Colors.actionPrimary, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
                    }
                    .buttonStyle(.plain)

                    if openNowOnly {
                        Button(action: onResetOpenNow) {
                            Text(t.text("showAll", locale: locale))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(DesignTokens.Colors.inkPrimary)
                                .padding(.horizontal, 16)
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
                .padding(.top, 6)
            } else {
                Text(t.text("emptyDefaultTitle", locale: locale))
                    .font(.headline)
                    .foregroundStyle(DesignTokens.Colors.inkPrimary)
                    .multilineTextAlignment(.center)
                Text(t.text("emptyDefaultBody", locale: locale))
                    .font(.footnote)
                    .foregroundStyle(DesignTokens.Colors.inkBody)
                    .multilineTextAlignment(.center)
                Button(action: onOpenLocationPicker) {
                    Text(t.text("locationChange", locale: locale))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(DesignTokens.Colors.actionPrimaryText)
                        .padding(.horizontal, 18)
                        .frame(minHeight: DesignTokens.touchTargetMin)
                        .background(DesignTokens.Colors.actionPrimary, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
                }
                .buttonStyle(.plain)
                .padding(.top, 6)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(DesignTokens.Colors.surface, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.lg)
                .stroke(DesignTokens.Colors.hairline, lineWidth: 1)
        )
    }

    private var footerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(t.text("privacyNote", locale: locale))
                .font(.caption)
                .foregroundStyle(DesignTokens.Colors.inkBody)
            Text(t.text("attribution", locale: locale))
                .font(.caption2)
                .foregroundStyle(DesignTokens.Colors.inkMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, DesignTokens.Spacing.sm)
    }
}
