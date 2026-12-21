import Foundation
import Testing
@testable import Domain

@Suite("@REQ-045 Base de datos local de plantas")
struct LocalPlantCatalogTests {
    @Test("Contiene al menos 100 especies comunes con fuente localCatalog")
    func catalogContainsCommonSpeciesWithLocalSource() {
        #expect(LocalPlantCatalog.allEntries.count >= 100)
        #expect(LocalPlantCatalog.allEntries.allSatisfy { $0.careGuide.source == .localCatalog })
        #expect(LocalPlantCatalog.entry(for: "Aspidistra elatior")?.species.commonName == "Pilistra")
    }

    @Test("Resuelve especies por nombre científico, común, alias y sin tildes ni mayúsculas")
    func resolvesByScientificCommonAliasAndInsensitive() {
        let byScientific = LocalPlantCatalog.entry(for: "Monstera deliciosa")
        #expect(byScientific?.species.commonName == "Costilla de Adán")
        #expect(byScientific?.careGuide.lightSummary == "Luz indirecta brillante")
        #expect(byScientific?.careGuide.toxicToPets == true)

        let byAlias = LocalPlantCatalog.entry(for: "lengua de suegra")
        #expect(byAlias?.species.scientificName == "Dracaena trifasciata")

        let byNoAccent = LocalPlantCatalog.entry(for: "costilla de adan")
        #expect(byNoAccent?.species.scientificName == "Monstera deliciosa")

        let byGenus = LocalPlantCatalog.entry(for: "Monstera obliqua")
        #expect(byGenus?.species.scientificName == "Monstera deliciosa")

        #expect(LocalPlantCatalog.careGuide(for: "Especie inventada xyz") == nil)
    }

    @Test("searchSpecies devuelve populares si la consulta está vacía y filtra por texto")
    func searchSpeciesFiltersCatalog() {
        let popular = LocalPlantCatalog.searchSpecies("", limit: 6)
        #expect(popular.count == 6)

        let romero = LocalPlantCatalog.searchSpecies("romero")
        #expect(romero.contains { $0.scientificName == "Salvia rosmarinus" })

        let sanse = LocalPlantCatalog.searchSpecies("sansevieria")
        #expect(sanse.contains { $0.scientificName == "Dracaena trifasciata" })
    }

    @Test("WateringProfile y SpeciesEnvironmentNeeds usan primero el catálogo local")
    func wateringAndEnvironmentUseLocalCatalog() {
        let sanseWater = WateringProfile.forSpecies("Dracaena trifasciata")
        #expect(sanseWater.baseIntervalDays >= 14)

        let oleaNeeds = SpeciesEnvironmentNeeds.forSpecies("Olea europaea")
        #expect(oleaNeeds.indoorOnly == false)
        #expect(oleaNeeds.coldSensitive == false)
    }

    @Test("CareGuide decodifica JSON antiguo sin campo source con fallback remoteAI")
    func careGuideDecodesLegacyJSONWithoutSource() throws {
        let legacyJSON = """
        {
          "speciesScientificName": "Monstera deliciosa",
          "lightSummary": "Luz media",
          "wateringSummary": "Cada 7 días",
          "humiditySummary": "60 %",
          "temperatureSummary": "18-26 °C",
          "toxicToPets": true
        }
        """
        let decoded = try JSONDecoder().decode(CareGuide.self, from: Data(legacyJSON.utf8))
        #expect(decoded.source == .remoteAI)
    }

    @Test("InMemoryGardenRepository guarda, recupera y borra fichas de cuidados")
    func repositoryPersistsCareGuides() async throws {
        let repo = InMemoryGardenRepository()
        let guide = CareGuide(
            speciesScientificName: "Calathea orbifolia",
            lightSummary: "Luz indirecta suave",
            wateringSummary: "Mantener ligeramente húmeda",
            humiditySummary: "Alta (60-70 %)",
            temperatureSummary: "18-25 °C",
            toxicToPets: false,
            source: .cachedAI
        )
        try await repo.saveCareGuide(guide)
        let loaded = await repo.fetchCareGuide(forScientificName: "calathea orbifolia")
        #expect(loaded == guide)

        await repo.deleteHouse()
        #expect(await repo.fetchCareGuide(forScientificName: "Calathea orbifolia") == nil)
    }
}
