import Foundation

public struct PlantCatalogEntry: Sendable, Equatable {
    public let species: Species
    public let aliases: [String]
    public let careGuide: CareGuide
    public let wateringProfile: WateringProfile
    public let environmentNeeds: SpeciesEnvironmentNeeds

    public init(
        scientificName: String,
        commonName: String,
        aliases: [String] = [],
        lightSummary: String,
        wateringSummary: String,
        humiditySummary: String,
        temperatureSummary: String,
        toxicToPets: Bool,
        wateringProfile: WateringProfile,
        environmentNeeds: SpeciesEnvironmentNeeds
    ) {
        self.species = try! Species(scientificName: scientificName, commonName: commonName)
        self.aliases = aliases
        self.careGuide = CareGuide(
            speciesScientificName: scientificName,
            lightSummary: lightSummary,
            wateringSummary: wateringSummary,
            humiditySummary: humiditySummary,
            temperatureSummary: temperatureSummary,
            toxicToPets: toxicToPets,
            source: .localCatalog
        )
        self.wateringProfile = wateringProfile
        self.environmentNeeds = environmentNeeds
    }
}

/// Base de datos local de 36 especies comunes en España para resolver fichas, riego y
/// necesidades ambientales sin depender siempre de Gemini (@REQ-045).
public enum LocalPlantCatalog {
    public static let allEntries: [PlantCatalogEntry] = [
        PlantCatalogEntry(
            scientificName: "Monstera deliciosa", commonName: "Costilla de Adán",
            aliases: ["monstera", "cerimán"],
            lightSummary: "Luz indirecta brillante", wateringSummary: "Cuando los primeros 3 cm estén secos (7 días aprox.)",
            humiditySummary: "Alta (60 % ideal)", temperatureSummary: "18–27 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 350),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Salvia rosmarinus", commonName: "Romero",
            aliases: ["rosmarinus officinalis", "rosmarinus"],
            lightSummary: "Sol directo varias horas al día", wateringSummary: "Moderado; deja secar el sustrato entre riegos",
            humiditySummary: "Baja o media", temperatureSummary: "0–35 °C (resiste heladas leves)", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 8, baseAmountMilliliters: 250),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Epipremnum aureum", commonName: "Potus",
            aliases: ["pothos", "poto"],
            lightSummary: "Luz media o indirecta brillante", wateringSummary: "Cada 7–10 días dejando secar la capa superior",
            humiditySummary: "Media (40–60 %)", temperatureSummary: "16–28 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 8, baseAmountMilliliters: 250),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .low, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Ocimum basilicum", commonName: "Albahaca",
            aliases: ["basilicum"],
            lightSummary: "Sol directo o mucha luz cálida", wateringSummary: "Frecuente, sustrato ligeramente húmedo sin encharcar",
            humiditySummary: "Media (50 %)", temperatureSummary: "15–30 °C (sensible al frío)", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 3, baseAmountMilliliters: 200),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Ficus lyrata", commonName: "Ficus hoja de violín",
            aliases: ["fiddle leaf fig"],
            lightSummary: "Mucha luz filtrada junto a ventana", wateringSummary: "Cada 7–10 días cuando seque el primer tercio",
            humiditySummary: "Media-alta (50–60 %)", temperatureSummary: "18–26 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 9, baseAmountMilliliters: 380),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Ficus elastica", commonName: "Árbol del caucho",
            aliases: ["ficus robusta", "caucho"],
            lightSummary: "Luz indirecta brillante", wateringSummary: "Cada 8–12 días dejando secar 4 cm",
            humiditySummary: "Media (45–55 %)", temperatureSummary: "16–27 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 10, baseAmountMilliliters: 320),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Ficus benjamina", commonName: "Ficus benjamina",
            aliases: ["benjamina"],
            lightSummary: "Mucha luz sin sol fuerte de mediodía", wateringSummary: "Cada 7 días en temporada cálida",
            humiditySummary: "Media (50 %)", temperatureSummary: "16–26 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 300),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Goeppertia insignis", commonName: "Calathea",
            aliases: ["calathea lancifolia", "calatea", "goeppertia"],
            lightSummary: "Luz indirecta suave o media", wateringSummary: "Sustrato húmedo sin encharcar (agua sin cal)",
            humiditySummary: "Alta (60–75 %)", temperatureSummary: "18–25 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 5, baseAmountMilliliters: 250),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Dracaena trifasciata", commonName: "Sansevieria",
            aliases: ["sansevieria trifasciata", "lengua de suegra", "espada de san jorge"],
            lightSummary: "Desde poca luz hasta mucha luz indirecta", wateringSummary: "Muy escaso: cada 18–21 días",
            humiditySummary: "Baja", temperatureSummary: "12–30 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 18, baseAmountMilliliters: 120),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .low, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Zamioculcas zamiifolia", commonName: "Zamioculca",
            aliases: ["zz plant", "zamioculcas"],
            lightSummary: "Tolera poca luz y luz media indirecta", wateringSummary: "Muy espaciado: cada 16–21 días",
            humiditySummary: "Baja", temperatureSummary: "15–28 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 18, baseAmountMilliliters: 150),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .low, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Spathiphyllum wallisii", commonName: "Espatifilo",
            aliases: ["lirio de la paz", "cuna de moisés"],
            lightSummary: "Luz indirecta media", wateringSummary: "Cada 5–7 días; le gusta sustrato fresco",
            humiditySummary: "Alta (55–70 %)", temperatureSummary: "18–26 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 6, baseAmountMilliliters: 260),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Chlorophytum comosum", commonName: "Cinta",
            aliases: ["malamadre", "lazo de amor"],
            lightSummary: "Luz indirecta media o brillante", wateringSummary: "Cada 6–8 días en primavera-verano",
            humiditySummary: "Media (45–60 %)", temperatureSummary: "12–28 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 200),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Aloe vera", commonName: "Aloe vera",
            aliases: ["sábila", "aloe"],
            lightSummary: "Mucha luz o sol suave", wateringSummary: "Escaso: cada 14–18 días, drenaje total",
            humiditySummary: "Baja", temperatureSummary: "8–32 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 16, baseAmountMilliliters: 120),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Crassula ovata", commonName: "Árbol de jade",
            aliases: ["planta del dinero", "jade", "crassula"],
            lightSummary: "Mucha luz o sol directo suave", wateringSummary: "Cada 14–18 días dejando secar del todo",
            humiditySummary: "Baja", temperatureSummary: "7–30 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 15, baseAmountMilliliters: 120),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Opuntia ficus-indica", commonName: "Cactus",
            aliases: ["chumbera", "nopal", "opuntia"],
            lightSummary: "Sol directo intenso", wateringSummary: "Muy escaso: cada 21 días aprox.",
            humiditySummary: "Baja", temperatureSummary: "5–38 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 21, baseAmountMilliliters: 80),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Lavandula angustifolia", commonName: "Lavanda",
            aliases: ["espliego", "lavandula"],
            lightSummary: "Sol directo pleno (mín. 6 horas)", wateringSummary: "Moderado-bajo: cada 8–10 días",
            humiditySummary: "Baja", temperatureSummary: "-5–35 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 9, baseAmountMilliliters: 220),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Mentha spicata", commonName: "Menta",
            aliases: ["hierbabuena", "mentha"],
            lightSummary: "Sol suave o semisombra luminosa", wateringSummary: "Frecuente: mantén la tierra húmeda",
            humiditySummary: "Media-alta", temperatureSummary: "5–28 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 3, baseAmountMilliliters: 220),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Petroselinum crispum", commonName: "Perejil",
            aliases: ["perejil rizado", "perejil liso"],
            lightSummary: "Sol suave o semisombra luminosa", wateringSummary: "Frecuente sin encharcar (cada 3–4 días)",
            humiditySummary: "Media", temperatureSummary: "8–26 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 4, baseAmountMilliliters: 180),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Hedera helix", commonName: "Hiedra",
            aliases: ["hiedra común", "hedera"],
            lightSummary: "Luz indirecta media o sombra luminosa", wateringSummary: "Cada 6–8 días manteniendo frescor",
            humiditySummary: "Media (50 %)", temperatureSummary: "0–25 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 200),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Nephrolepis exaltata", commonName: "Helecho",
            aliases: ["helecho de boston", "helecho rizado"],
            lightSummary: "Luz filtrada o sombra luminosa", wateringSummary: "Frecuente: sustrato húmedo siempre",
            humiditySummary: "Alta (60–75 %)", temperatureSummary: "15–24 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 4, baseAmountMilliliters: 240),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Pilea peperomioides", commonName: "Planta del dinero china",
            aliases: ["pilea", "planta del misionero"],
            lightSummary: "Mucha luz indirecta", wateringSummary: "Cada 7–10 días dejando secar la capa superior",
            humiditySummary: "Media (45–55 %)", temperatureSummary: "15–26 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 8, baseAmountMilliliters: 180),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Strelitzia reginae", commonName: "Ave del paraíso",
            aliases: ["strelitzia", "esterlicia"],
            lightSummary: "Mucha luz o sol directo suave", wateringSummary: "Cada 7 días en temporada de crecimiento",
            humiditySummary: "Media (50 %)", temperatureSummary: "10–30 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 380),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Philodendron hederaceum", commonName: "Filodendro trepador",
            aliases: ["filodendro", "philodendron"],
            lightSummary: "Luz indirecta media o brillante", wateringSummary: "Cada 7 días dejando secar 2–3 cm",
            humiditySummary: "Media-alta (55–65 %)", temperatureSummary: "18–27 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 230),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Anthurium andraeanum", commonName: "Anturio",
            aliases: ["anthurium", "flor de flamenco"],
            lightSummary: "Mucha luz indirecta sin sol directo", wateringSummary: "Cada 6–8 días con agua blanda",
            humiditySummary: "Alta (60–75 %)", temperatureSummary: "18–26 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 220),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Phalaenopsis amabilis", commonName: "Orquídea",
            aliases: ["phalaenopsis", "orquídea mariposa"],
            lightSummary: "Mucha luz indirecta filtrada", wateringSummary: "Cada 7–10 días por inmersión breve",
            humiditySummary: "Alta (55–70 %)", temperatureSummary: "18–26 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 9, baseAmountMilliliters: 120),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Pelargonium zonale", commonName: "Geranio",
            aliases: ["pelargonium", "gitanilla"],
            lightSummary: "Sol directo varias horas al día", wateringSummary: "Cada 4–6 días en verano sin mojar hojas",
            humiditySummary: "Baja o media", temperatureSummary: "5–32 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 5, baseAmountMilliliters: 250),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Rosa chinensis", commonName: "Rosal",
            aliases: ["rosa", "rosal miniatura"],
            lightSummary: "Sol directo pleno", wateringSummary: "Regular: cada 4–5 días en floración",
            humiditySummary: "Media", temperatureSummary: "0–32 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 5, baseAmountMilliliters: 300),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Citrus limon", commonName: "Limonero",
            aliases: ["limón", "citrus"],
            lightSummary: "Sol directo pleno", wateringSummary: "Cada 5–7 días profundo en temporada cálida",
            humiditySummary: "Media", temperatureSummary: "4–35 °C (protege ante heladas fuertes)", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 6, baseAmountMilliliters: 600),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Olea europaea", commonName: "Olivo",
            aliases: ["olivo ornamental", "acebuche"],
            lightSummary: "Sol directo pleno", wateringSummary: "Moderado: cada 10–14 días en maceta",
            humiditySummary: "Baja", temperatureSummary: "-5–38 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 12, baseAmountMilliliters: 500),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Bougainvillea glabra", commonName: "Buganvilla",
            aliases: ["bugambilia", "veranera"],
            lightSummary: "Sol directo pleno", wateringSummary: "Espaciado entre riegos (cada 7–10 días)",
            humiditySummary: "Baja", temperatureSummary: "5–38 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 8, baseAmountMilliliters: 350),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Jasminum officinale", commonName: "Jazmín",
            aliases: ["jazmín común", "jasminum"],
            lightSummary: "Sol directo o semisombra muy luminosa", wateringSummary: "Cada 4–6 días en época cálida",
            humiditySummary: "Media", temperatureSummary: "2–32 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 5, baseAmountMilliliters: 300),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Thymus vulgaris", commonName: "Tomillo",
            aliases: ["thymus"],
            lightSummary: "Sol directo pleno", wateringSummary: "Escaso: deja secar bien la tierra",
            humiditySummary: "Baja", temperatureSummary: "-5–35 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 9, baseAmountMilliliters: 160),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Salvia officinalis", commonName: "Salvia",
            aliases: ["salvia común"],
            lightSummary: "Sol directo", wateringSummary: "Moderado cada 7–9 días",
            humiditySummary: "Baja-media", temperatureSummary: "-2–33 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 8, baseAmountMilliliters: 200),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Chrysalidocarpus lutescens", commonName: "Areca",
            aliases: ["palmera areca", "dypsis lutescens"],
            lightSummary: "Mucha luz indirecta brillante", wateringSummary: "Cada 6–8 días manteniendo drenaje",
            humiditySummary: "Alta (55–65 %)", temperatureSummary: "18–27 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 350),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Chamaedorea elegans", commonName: "Palma de salón",
            aliases: ["palmera de salón", "chamaedorea"],
            lightSummary: "Luz indirecta media o poca luz", wateringSummary: "Cada 7–10 días sin encharcar",
            humiditySummary: "Media-alta (50–65 %)", temperatureSummary: "16–26 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 9, baseAmountMilliliters: 240),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .low, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Echeveria elegans", commonName: "Echeveria",
            aliases: ["rosa de alabastro", "suculenta"],
            lightSummary: "Mucha luz o sol directo suave", wateringSummary: "Cada 14–20 días evitando mojar la roseta",
            humiditySummary: "Baja", temperatureSummary: "7–32 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 16, baseAmountMilliliters: 80),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: true)
        ),
    ]

    public static func entry(for query: String) -> PlantCatalogEntry? {
        let key = normalize(query)
        guard !key.isEmpty else { return nil }

        // 1. Coincidencia exacta por nombre científico, común o alias.
        if let exact = allEntries.first(where: { entry in
            normalize(entry.species.scientificName) == key
                || normalize(entry.species.commonName ?? "") == key
                || entry.aliases.contains(where: { normalize($0) == key })
        }) {
            return exact
        }

        // 2. Coincidencia por género científico (ej. "Monstera adansonii" → "Monstera deliciosa").
        let words = key.split(separator: " ")
        if words.count >= 2, let genus = words.first {
            return allEntries.first { entry in
                normalize(entry.species.scientificName).split(separator: " ").first == genus
            }
        }
        return nil
    }

    public static func careGuide(for scientificName: String) -> CareGuide? {
        entry(for: scientificName)?.careGuide
    }

    /// Número de lámina Pokédex (1...36) dentro del catálogo local (@REQ-053).
    public static func pokedexNumber(for scientificName: String) -> Int? {
        let key = normalize(scientificName)
        guard !key.isEmpty else { return nil }
        if let idx = allEntries.firstIndex(where: { normalize($0.species.scientificName) == key }) {
            return idx + 1
        }
        return nil
    }

    public static func searchSpecies(_ query: String, limit: Int = 8) -> [Species] {
        let cleaned = normalize(query)
        guard !cleaned.isEmpty else {
            return Array(allEntries.prefix(limit).map(\.species))
        }
        return Array(
            allEntries.filter { entry in
                normalize(entry.species.scientificName).contains(cleaned)
                    || normalize(entry.species.commonName ?? "").contains(cleaned)
                    || entry.aliases.contains(where: { normalize($0).contains(cleaned) })
            }
            .prefix(limit)
            .map(\.species)
        )
    }

    private static func normalize(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
    }
}
