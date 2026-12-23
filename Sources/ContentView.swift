import CoreLocation
import MapKit
import SwiftUI

struct ContentView: View {
    @AppStorage("nearest-pharmacy-lang") private var storedLocaleRaw: String = AppLocale.en.rawValue
    @Environment(\.scenePhase) private var scenePhase

    @State private var activeLocale: AppLocale = Self.initialLocale()
    @State private var locationService = LocationService()
    @State private var locationSource: ActiveLocationSource = .defaultPreset
    @State private var allPharmacies: [Pharmacy] = CopyStore.loadBundledPharmacies()
    @State private var evaluationTime = Date()
    @State private var searchQuery = ""
    @State private var openNowOnly = false
    @State private var visibleCount = 10
    @State private var selectedID: String?
    @State private var detailPharmacy: RankedPharmacy?
    @State private var showLocationPicker = false
    @State private var sheetDetent: PresentationDetent = .fraction(0.46)
    @State private var cameraPosition: MapCameraPosition = .region(
        Self.regionCenteredAboveSheet(for: CityPreset.helsinkiCentral.coordinates)
    )
    @State private var didHandleLaunchArgs = false

    private static let collapsedDetent: PresentationDetent = .height(88)
    private static let halfDetent: PresentationDetent = .fraction(0.46)
    private static let expandedDetent: PresentationDetent = .fraction(0.84)

    private static func initialLocale() -> AppLocale {
        let args = CommandLine.arguments
        if let idx = args.firstIndex(of: "-ui-locale"),
           idx + 1 < args.count,
           let launchLocale = AppLocale(rawValue: args[idx + 1].lowercased()) {
            return launchLocale
        }
        let saved = UserDefaults.standard.string(forKey: "nearest-pharmacy-lang") ?? AppLocale.en.rawValue
        return AppLocale(rawValue: saved) ?? .en
    }

    private static func regionCenteredAboveSheet(
        for coordinates: Coordinates,
        spanDelta: CLLocationDegrees = 0.042
    ) -> MKCoordinateRegion {
        // Shift camera center slightly south so the active point sits cleanly above the half-open sheet.
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(
                latitude: coordinates.latitude - spanDelta * 0.16,
                longitude: coordinates.longitude
            ),
            span: MKCoordinateSpan(latitudeDelta: spanDelta, longitudeDelta: spanDelta)
        )
    }

    private var activeCoordinates: Coordinates {
        switch locationSource {
        case .defaultPreset:
            return CityPreset.helsinkiCentral.coordinates
        case .gps(let coords):
            return coords
        case .preset(let preset):
            return preset.coordinates
        case .custom(let coords, _):
            return coords
        }
    }

    private var activeLocationName: String {
        switch locationSource {
        case .defaultPreset:
            return CityPreset.helsinkiCentral.displayName(for: activeLocale)
        case .gps:
            return CopyStore.shared.text("locationUsingGps", locale: activeLocale)
        case .preset(let preset):
            return preset.displayName(for: activeLocale)
        case .custom(_, let label):
            return label
        }
    }

    private var rankedPharmacies: [RankedPharmacy] {
        PharmacyRanking.rankPharmacies(
            allPharmacies,
            userLat: activeCoordinates.latitude,
            userLon: activeCoordinates.longitude,
            at: evaluationTime
        )
    }

    private var filteredPharmacies: [RankedPharmacy] {
        let base = openNowOnly ? rankedPharmacies.filter { $0.status == .open } : rankedPharmacies
        return NordicSearch.filter(base, query: searchQuery)
    }

    private var mapPharmacies: [RankedPharmacy] {
        let limited = Array(filteredPharmacies.prefix(160))
        if let selectedID,
           !limited.contains(where: { $0.id == selectedID }),
           let selected = filteredPharmacies.first(where: { $0.id == selectedID }) {
            return limited + [selected]
        }
        return limited
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            mapLayer
                .ignoresSafeArea()

            locateMeButton
                .padding(.top, 12)
                .padding(.trailing, 14)
        }
        .sheet(isPresented: .constant(true)) {
            PharmacySheetContent(
                locale: activeLocale,
                locationSource: locationSource,
                locationPermissionState: locationService.state,
                activeLocationName: activeLocationName,
                searchQuery: $searchQuery,
                openNowOnly: $openNowOnly,
                filteredItems: filteredPharmacies,
                visibleCount: visibleCount,
                selectedID: selectedID,
                isExpanded: sheetDetent == Self.expandedDetent,
                onSelectLocale: selectLocale,
                onToggleSheetHeight: toggleSheetHeight,
                onRequestLocation: { locationService.requestLocation() },
                onOpenLocationPicker: { showLocationPicker = true },
                onSelectPharmacy: selectFromList,
                onOpenDetail: { detailPharmacy = $0 },
                onShowMore: { visibleCount += 10 },
                onResetOpenNow: {
                    openNowOnly = false
                    visibleCount = 10
                },
                onClearSearch: {
                    searchQuery = ""
                    visibleCount = 10
                }
            )
            .presentationDetents(
                [Self.collapsedDetent, Self.halfDetent, Self.expandedDetent],
                selection: $sheetDetent
            )
            .presentationBackgroundInteraction(.enabled(upThrough: Self.halfDetent))
            .interactiveDismissDisabled(true)
            .presentationCornerRadius(DesignTokens.Radius.sheet)
            .presentationDragIndicator(.hidden)
            .sheet(item: $detailPharmacy) { item in
                PharmacyDetailSheet(pharmacy: item, locale: activeLocale)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(DesignTokens.Radius.sheet)
            }
            .sheet(isPresented: $showLocationPicker) {
                LocationPickerSheet(
                    locale: activeLocale,
                    initialCoordinates: activeCoordinates,
                    onSelectPreset: applyPreset,
                    onApplyCustom: applyCustomCoordinates
                )
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(DesignTokens.Radius.sheet)
            }
        }
        .onChange(of: locationService.state) { _, newState in
            if case .granted(let coords) = newState {
                locationSource = .gps(coords)
                visibleCount = 10
                withAnimation(.easeInOut(duration: 0.35)) {
                    cameraPosition = .region(Self.regionCenteredAboveSheet(for: coords))
                }
            }
        }
        .onChange(of: searchQuery) { _, _ in
            visibleCount = 10
        }
        .onChange(of: openNowOnly) { _, _ in
            visibleCount = 10
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                evaluationTime = Date()
            }
        }
        .task {
            if !didHandleLaunchArgs {
                didHandleLaunchArgs = true
                await handleLaunchArguments()
            }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                evaluationTime = Date()
            }
        }
    }

    private var mapLayer: some View {
        Map(position: $cameraPosition) {
            if case .gps(let coords) = locationSource {
                Annotation("", coordinate: coords.clCoordinate) {
                    Circle()
                        .fill(Color.blue)
                        .frame(width: 14, height: 14)
                        .overlay(
                            Circle()
                                .stroke(Color.white, lineWidth: 2.5)
                        )
                        .shadow(color: Color.black.opacity(0.22), radius: 4, y: 2)
                }
            }

            ForEach(mapPharmacies) { item in
                let isSelected = item.id == selectedID
                let colors = DesignTokens.statusColors(for: item.status)
                Annotation(item.pharmacy.name, coordinate: item.pharmacy.coordinate) {
                    Button {
                        selectFromMap(item)
                    } label: {
                        ZStack {
                            Circle()
                                .fill(colors.dot)
                                .frame(width: isSelected ? 22 : 16, height: isSelected ? 22 : 16)
                                .overlay(
                                    Circle()
                                        .stroke(Color.white, lineWidth: isSelected ? 3 : 2)
                                )
                                .shadow(
                                    color: DesignTokens.Colors.inkPrimary.opacity(isSelected ? 0.34 : 0.2),
                                    radius: isSelected ? 6 : 3,
                                    y: 2
                                )
                        }
                        .frame(width: DesignTokens.touchTargetMin, height: DesignTokens.touchTargetMin)
                        .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(
                        "\(item.pharmacy.name), \(CopyStore.shared.text(item.status.copyKey, locale: activeLocale))"
                    )
                }
            }
        }
        .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
        .accessibilityLabel(CopyStore.shared.text("mapAriaLabel", locale: activeLocale))
    }

    private var locateMeButton: some View {
        let isLocating = locationService.state == .locating
        let label = CopyStore.shared.text(
            isLocating ? "locationLocating" : "locationLocateMe",
            locale: activeLocale
        )
        return Button {
            locationService.requestLocation()
        } label: {
            HStack(spacing: 6) {
                if isLocating {
                    ProgressView()
                        .controlSize(.small)
                        .tint(DesignTokens.Colors.inkPrimary)
                } else {
                    Image(systemName: "location.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(DesignTokens.Colors.statusOpenText)
                }
                Text(label)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DesignTokens.Colors.inkPrimary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: DesignTokens.touchTargetMin)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(
                Capsule()
                    .stroke(DesignTokens.Colors.hairline, lineWidth: 1)
            )
            .shadow(color: DesignTokens.Colors.inkPrimary.opacity(0.1), radius: 8, y: 3)
        }
        .buttonStyle(.plain)
        .disabled(isLocating)
    }

    private func selectLocale(_ locale: AppLocale) {
        activeLocale = locale
        storedLocaleRaw = locale.rawValue
    }

    private func toggleSheetHeight() {
        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
            if sheetDetent == Self.collapsedDetent {
                sheetDetent = Self.expandedDetent
            } else {
                sheetDetent = Self.collapsedDetent
            }
        }
    }

    private func selectFromList(_ item: RankedPharmacy) {
        if selectedID == item.id {
            detailPharmacy = item
            return
        }
        selectedID = item.id
        withAnimation(.easeInOut(duration: 0.3)) {
            cameraPosition = .region(
                Self.regionCenteredAboveSheet(
                    for: Coordinates(latitude: item.pharmacy.latitude, longitude: item.pharmacy.longitude),
                    spanDelta: 0.025
                )
            )
        }
    }

    private func selectFromMap(_ item: RankedPharmacy) {
        selectedID = item.id
        withAnimation(.easeInOut(duration: 0.3)) {
            cameraPosition = .region(
                Self.regionCenteredAboveSheet(
                    for: Coordinates(latitude: item.pharmacy.latitude, longitude: item.pharmacy.longitude),
                    spanDelta: 0.028
                )
            )
        }
        detailPharmacy = item
    }

    private func applyPreset(_ preset: CityPreset) {
        locationSource = .preset(preset)
        selectedID = nil
        visibleCount = 10
        withAnimation(.easeInOut(duration: 0.35)) {
            cameraPosition = .region(Self.regionCenteredAboveSheet(for: preset.coordinates))
        }
    }

    private func applyCustomCoordinates(_ coords: Coordinates, label: String) {
        locationSource = .custom(coords, label)
        selectedID = nil
        visibleCount = 10
        withAnimation(.easeInOut(duration: 0.35)) {
            cameraPosition = .region(Self.regionCenteredAboveSheet(for: coords))
        }
    }

    private func handleLaunchArguments() async {
        guard CommandLine.arguments.contains("-ui-open-first-detail") else { return }
        try? await Task.sleep(for: .milliseconds(700))
        if let target = rankedPharmacies.first(where: { !($0.pharmacy.openingHours ?? "").isEmpty })
            ?? rankedPharmacies.first {
            selectedID = target.id
            detailPharmacy = target
        }
    }
}
