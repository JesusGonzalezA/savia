import DesignSystem
import Domain
import SwiftUI

struct HouseFormSheet: View {
    let store: GardenStore
    let existingHouse: House?

    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var addressQuery: String = ""
    @State private var searchResults: [LocationSearchResult] = []
    @State private var selectedLocation: ApproximateLocation?
    @State private var errorMessage: String?
    @State private var isSearching = false

    init(store: GardenStore, existingHouse: House?) {
        self.store = store
        self.existingHouse = existingHouse
        _name = State(initialValue: existingHouse?.name ?? "")
        _selectedLocation = State(initialValue: existingHouse?.location)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                    SaviaBanner(
                        variant: .info,
                        title: "Tu privacidad es lo primero",
                        message: "La ubicación solo sirve para conocer el clima de tu zona. Se guarda redondeada a ~1 km, nunca tu dirección exacta.",
                        icon: "lock.shield.fill"
                    )

                    if let errorMessage {
                        SaviaBanner(
                            variant: .danger,
                            title: "Revisa los datos",
                            message: errorMessage
                        )
                    }

                    VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                        Text("Nombre de tu casa")
                            .font(SaviaTypography.bodyStrong)
                            .foregroundStyle(SaviaColor.text)

                        TextField("Por ejemplo, Mi piso", text: $name)
                            .font(SaviaTypography.body)
                            .padding(SaviaSpacing.md)
                            .frame(minHeight: SaviaTouchTarget.minSize)
                            .background(
                                SaviaColor.surface,
                                in: RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                                    .strokeBorder(SaviaColor.border, lineWidth: SaviaBorder.standard)
                            }
                            .accessibilityLabel("Nombre de la casa")
                    }

                    VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                        Text("Ubicación aproximada")
                            .font(SaviaTypography.bodyStrong)
                            .foregroundStyle(SaviaColor.text)

                        if let selectedLocation {
                            SaviaCard(isSelected: true, isCompact: true) {
                                HStack(spacing: SaviaSpacing.sm) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(SaviaColor.primary)
                                        .accessibilityHidden(true)
                                    Text(selectedLocation.displayName)
                                        .font(SaviaTypography.bodyStrong)
                                        .foregroundStyle(SaviaColor.text)
                                }
                            }
                        }

                        SaviaButton(
                            "Usar ubicación actual",
                            variant: .secondary,
                            icon: "location.fill",
                            fullWidth: true
                        ) {
                            useSimulatedCurrentLocation()
                        }

                        Text("O escribe tu ciudad o dirección")
                            .font(SaviaTypography.subhead)
                            .foregroundStyle(SaviaColor.textMuted)
                            .padding(.top, SaviaSpacing.xs)

                        HStack(spacing: SaviaSpacing.sm) {
                            TextField("Calle de Alcalá 50, Madrid", text: $addressQuery)
                                .font(SaviaTypography.body)
                                .padding(SaviaSpacing.md)
                                .frame(minHeight: SaviaTouchTarget.minSize)
                                .background(
                                    SaviaColor.surface,
                                    in: RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                                )
                                .overlay {
                                    RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                                        .strokeBorder(SaviaColor.border, lineWidth: SaviaBorder.standard)
                                }
                                .accessibilityLabel("Buscar dirección o ciudad")

                            SaviaButton("Buscar", size: .compact) {
                                Task { await performSearch() }
                            }
                            .disabled(isSearching)
                        }

                        if !searchResults.isEmpty {
                            VStack(spacing: SaviaSpacing.sm) {
                                ForEach(searchResults) { result in
                                    Button {
                                        selectSearchResult(result)
                                    } label: {
                                        SaviaCard(
                                            isSelected: selectedLocation?.zoneLabel == result.zoneLabel,
                                            isCompact: true
                                        ) {
                                            HStack {
                                                Text(result.displayTitle)
                                                    .font(SaviaTypography.bodyStrong)
                                                    .foregroundStyle(SaviaColor.text)
                                                Spacer()
                                                Image(systemName: "mappin")
                                                    .foregroundStyle(SaviaColor.primary)
                                                    .accessibilityHidden(true)
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Elegir \(result.displayTitle)")
                                }
                            }
                        }
                    }

                }
                .padding(SaviaSpacing.lg)
            }
            .scrollDismissesKeyboard(.interactively)

            VStack(spacing: 0) {
                Divider()
                SaviaButton(
                    existingHouse == nil ? "Guardar casa" : "Guardar cambios",
                    icon: "checkmark",
                    fullWidth: true
                ) {
                    Task { await saveHouse() }
                }
                .padding(.horizontal, SaviaSpacing.lg)
                .padding(.vertical, SaviaSpacing.sm)
            }
            .background(SaviaColor.bg)
            }
            .background(SaviaColor.bg)
            .navigationTitle(existingHouse == nil ? "Crear mi casa" : "Editar casa")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }

    private func useSimulatedCurrentLocation() {
        do {
            selectedLocation = try ApproximateLocation(
                exactLatitude: 40.41678,
                exactLongitude: -3.70379,
                zoneLabel: "Madrid"
            )
            errorMessage = nil
        } catch {
            errorMessage = GardenStore.userMessage(for: error)
        }
    }

    private func performSearch() async {
        isSearching = true
        defer { isSearching = false }
        errorMessage = nil
        do {
            searchResults = try await store.searchLocation(query: addressQuery)
        } catch {
            searchResults = []
            errorMessage = GardenStore.userMessage(for: error)
        }
    }

    private func selectSearchResult(_ result: LocationSearchResult) {
        do {
            selectedLocation = try ApproximateLocation(
                exactLatitude: result.latitude,
                exactLongitude: result.longitude,
                zoneLabel: result.zoneLabel
            )
            errorMessage = nil
        } catch {
            errorMessage = GardenStore.userMessage(for: error)
        }
    }

    private func saveHouse() async {
        errorMessage = nil
        guard let selectedLocation else {
            errorMessage = "Indica tu ubicación o busca tu ciudad antes de guardar"
            return
        }
        do {
            if existingHouse == nil {
                try await store.createHouse(name: name, location: selectedLocation)
            } else {
                try await store.updateHouse(name: name, location: selectedLocation)
            }
            dismiss()
        } catch {
            errorMessage = GardenStore.userMessage(for: error)
        }
    }
}
