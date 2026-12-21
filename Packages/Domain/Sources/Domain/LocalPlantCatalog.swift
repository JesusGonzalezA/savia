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
        PlantCatalogEntry(
            scientificName: "Aspidistra elatior", commonName: "Pilistra",
            aliases: ["aspidistra", "orejas de burro", "planta de hierro"],
            lightSummary: "Poca luz o semisombra interior", wateringSummary: "Moderado: cada 10–14 días dejando secar la superficie",
            humiditySummary: "Baja o media", temperatureSummary: "5–28 °C (muy resistente)", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 12, baseAmountMilliliters: 250),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .low, toleratesDirectSun: false, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Monstera adansonii", commonName: "Monstera monkey",
            aliases: ["monkey leaf", "costilla de adán pequeña"],
            lightSummary: "Luz indirecta brillante", wateringSummary: "Cada 6–8 días cuando seque la capa superior",
            humiditySummary: "Alta (60 %)", temperatureSummary: "18–27 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 240),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Calathea orbifolia", commonName: "Calathea orbifolia",
            aliases: ["goeppertia orbifolia", "orbifolia"],
            lightSummary: "Luz filtrada suave", wateringSummary: "Cada 5–7 días con agua sin cal",
            humiditySummary: "Alta (60–75 %)", temperatureSummary: "18–25 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 6, baseAmountMilliliters: 260),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Maranta leuconeura", commonName: "Planta de la oración",
            aliases: ["maranta", "calathea maranta"],
            lightSummary: "Luz indirecta suave o media", wateringSummary: "Cada 5–7 días manteniendo frescor",
            humiditySummary: "Alta (60 %)", temperatureSummary: "18–26 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 6, baseAmountMilliliters: 200),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Ficus microcarpa", commonName: "Ficus ginseng",
            aliases: ["bonsái ficus", "ficus retusa"],
            lightSummary: "Mucha luz indirecta sin sol fuerte", wateringSummary: "Cada 6–9 días cuando seque el sustrato superficial",
            humiditySummary: "Media (50 %)", temperatureSummary: "15–28 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 8, baseAmountMilliliters: 220),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Pachira aquatica", commonName: "Árbol del dinero",
            aliases: ["pachira", "castaño de guayana"],
            lightSummary: "Mucha luz indirecta", wateringSummary: "Cada 8–10 días con buen drenaje",
            humiditySummary: "Media-alta (55 %)", temperatureSummary: "16–27 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 9, baseAmountMilliliters: 320),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Dracaena marginata", commonName: "Drácena marginata",
            aliases: ["dracaena", "tronco del brasil fino"],
            lightSummary: "Luz indirecta media o brillante", wateringSummary: "Cada 10–12 días dejando secar 4 cm",
            humiditySummary: "Media", temperatureSummary: "16–27 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 11, baseAmountMilliliters: 260),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Dracaena fragrans", commonName: "Tronco de Brasil",
            aliases: ["palo de agua", "palo de brasil"],
            lightSummary: "Luz media indirecta", wateringSummary: "Cada 9–12 días sin encharcar",
            humiditySummary: "Media (50 %)", temperatureSummary: "16–26 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 10, baseAmountMilliliters: 280),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Yucca elephantipes", commonName: "Yuca de interior",
            aliases: ["yuca", "pie de elefante"],
            lightSummary: "Mucha luz o sol suave", wateringSummary: "Escaso: cada 12–16 días",
            humiditySummary: "Baja", temperatureSummary: "10–30 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 14, baseAmountMilliliters: 240),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Beaucarnea recurvata", commonName: "Pata de elefante",
            aliases: ["nolina", "beaucarnea"],
            lightSummary: "Mucha luz o sol directo suave", wateringSummary: "Muy escaso: cada 14–21 días",
            humiditySummary: "Baja", temperatureSummary: "10–30 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 16, baseAmountMilliliters: 180),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Schefflera arboricola", commonName: "Cheflera",
            aliases: ["árbol paraguas", "schefflera"],
            lightSummary: "Mucha luz indirecta", wateringSummary: "Cada 8–10 días dejando secar la capa superior",
            humiditySummary: "Media", temperatureSummary: "14–26 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 9, baseAmountMilliliters: 260),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Aglaonema commutatum", commonName: "Aglaonema",
            aliases: ["siempreverde chino"],
            lightSummary: "Poca luz o luz media indirecta", wateringSummary: "Cada 8–10 días sin encharcar",
            humiditySummary: "Media-alta (55 %)", temperatureSummary: "18–26 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 9, baseAmountMilliliters: 220),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .low, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Dieffenbachia seguine", commonName: "Diefenbaquia",
            aliases: ["caña muda", "dieffenbachia"],
            lightSummary: "Luz indirecta media", wateringSummary: "Cada 7–9 días dejando secar 2–3 cm",
            humiditySummary: "Media-alta (55 %)", temperatureSummary: "18–26 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 8, baseAmountMilliliters: 260),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Peperomia obtusifolia", commonName: "Peperomia",
            aliases: ["peperomia cuchara"],
            lightSummary: "Luz indirecta media o brillante", wateringSummary: "Cada 9–12 días cuando seque el sustrato",
            humiditySummary: "Media", temperatureSummary: "16–26 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 10, baseAmountMilliliters: 140),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Hoya carnosa", commonName: "Flor de cera",
            aliases: ["hoya", "planta de porcelana"],
            lightSummary: "Mucha luz indirecta", wateringSummary: "Cada 10–14 días dejando secar bien",
            humiditySummary: "Media", temperatureSummary: "15–28 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 12, baseAmountMilliliters: 160),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Curio rowleyanus", commonName: "Planta rosario",
            aliases: ["senecio rowleyanus", "collar de perlas"],
            lightSummary: "Mucha luz indirecta o sol suave matinal", wateringSummary: "Escaso: cada 14–18 días por inmersión",
            humiditySummary: "Baja", temperatureSummary: "12–28 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 15, baseAmountMilliliters: 100),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Ceropegia woodii", commonName: "Collar de corazones",
            aliases: ["cadena de corazones", "ceropegia"],
            lightSummary: "Mucha luz indirecta", wateringSummary: "Cada 12–16 días dejando secar completamente",
            humiditySummary: "Baja", temperatureSummary: "14–28 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 14, baseAmountMilliliters: 110),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Tradescantia zebrina", commonName: "Amor de hombre",
            aliases: ["tradescantia", "zebrina"],
            lightSummary: "Mucha luz indirecta para mantener el color", wateringSummary: "Cada 6–8 días manteniendo frescor",
            humiditySummary: "Media", temperatureSummary: "14–27 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 180),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Begonia maculata", commonName: "Begonia de lunares",
            aliases: ["begonia ala de ángel", "maculata"],
            lightSummary: "Mucha luz filtrada sin sol directo", wateringSummary: "Cada 6–8 días sin mojar las hojas",
            humiditySummary: "Alta (60 %)", temperatureSummary: "18–25 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 200),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Alocasia amazonica", commonName: "Oreja de elefante",
            aliases: ["alocasia polly", "alocasia"],
            lightSummary: "Mucha luz indirecta brillante", wateringSummary: "Cada 6–8 días dejando secar 2 cm",
            humiditySummary: "Alta (65 %)", temperatureSummary: "18–26 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 250),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Syngonium podophyllum", commonName: "Singonio",
            aliases: ["cabeza de flecha", "syngonium"],
            lightSummary: "Luz media o indirecta brillante", wateringSummary: "Cada 7–9 días dejando secar la capa superior",
            humiditySummary: "Media-alta (55 %)", temperatureSummary: "16–26 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 8, baseAmountMilliliters: 210),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Scindapsus pictus", commonName: "Potus plateado",
            aliases: ["scindapsus", "poto satinado"],
            lightSummary: "Luz indirecta media o brillante", wateringSummary: "Cada 8–10 días cuando las hojas empiecen a enrollarse",
            humiditySummary: "Media (50 %)", temperatureSummary: "18–27 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 9, baseAmountMilliliters: 200),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Ctenanthe burle-marxii", commonName: "Ctenanthe",
            aliases: ["espina de pescado", "planta rezadora"],
            lightSummary: "Luz indirecta suave", wateringSummary: "Cada 5–7 días con agua filtrada",
            humiditySummary: "Alta (60 %)", temperatureSummary: "18–25 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 6, baseAmountMilliliters: 210),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Howea forsteriana", commonName: "Kentia",
            aliases: ["palmera kentia", "howea"],
            lightSummary: "Luz media o poca luz indirecta", wateringSummary: "Cada 8–12 días con buen drenaje",
            humiditySummary: "Media (50 %)", temperatureSummary: "15–26 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 10, baseAmountMilliliters: 380),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .low, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Fatsia japonica", commonName: "Aralia",
            aliases: ["fatsia", "higuera de hoja grande"],
            lightSummary: "Semisombra o luz indirecta media", wateringSummary: "Cada 6–8 días manteniendo frescor",
            humiditySummary: "Media", temperatureSummary: "2–24 °C (soporta frescos)", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 300),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .low, toleratesDirectSun: false, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Asplenium nidus", commonName: "Helecho nido de ave",
            aliases: ["asplenium", "nido de ave"],
            lightSummary: "Luz filtrada o sombra luminosa", wateringSummary: "Cada 5–7 días regando el sustrato, no el centro",
            humiditySummary: "Alta (60–75 %)", temperatureSummary: "16–25 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 6, baseAmountMilliliters: 220),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Adiantum raddianum", commonName: "Culantrillo",
            aliases: ["helecho cabello de venus", "adiantum"],
            lightSummary: "Luz indirecta suave", wateringSummary: "Frecuente: cada 3–4 días sin dejar secar",
            humiditySummary: "Muy alta (70 %)", temperatureSummary: "16–24 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 4, baseAmountMilliliters: 200),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Platycerium bifurcatum", commonName: "Cuerno de alce",
            aliases: ["platycerium", "helecho cuerno de alce"],
            lightSummary: "Mucha luz indirecta", wateringSummary: "Cada 7–10 días por inmersión breve",
            humiditySummary: "Alta (60 %)", temperatureSummary: "15–26 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 8, baseAmountMilliliters: 180),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Tillandsia ionantha", commonName: "Clavel del aire",
            aliases: ["tillandsia", "planta del aire"],
            lightSummary: "Mucha luz indirecta brillante", wateringSummary: "Pulverizar 2–3 veces por semana o remojo semanal",
            humiditySummary: "Media-alta", temperatureSummary: "12–30 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 5, baseAmountMilliliters: 50),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Dionaea muscipula", commonName: "Venus atrapamoscas",
            aliases: ["planta carnívora", "dionaea"],
            lightSummary: "Sol directo o luz muy intensa", wateringSummary: "Mantener bandeja con agua destilada o de lluvia",
            humiditySummary: "Alta (60 %)", temperatureSummary: "5–30 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 3, baseAmountMilliliters: 90),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Haworthia fasciata", commonName: "Planta cebra",
            aliases: ["haworthia", "suculenta cebra"],
            lightSummary: "Mucha luz indirecta o sol suave", wateringSummary: "Cada 14–18 días dejando secar del todo",
            humiditySummary: "Baja", temperatureSummary: "10–30 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 16, baseAmountMilliliters: 70),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Sedum morganianum", commonName: "Cola de burro",
            aliases: ["sedum burrito", "sedum"],
            lightSummary: "Mucha luz o sol directo suave", wateringSummary: "Cada 14–18 días con drenaje excelente",
            humiditySummary: "Baja", temperatureSummary: "8–30 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 15, baseAmountMilliliters: 100),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Kalanchoe blossfeldiana", commonName: "Kalanchoe",
            aliases: ["calanchoe"],
            lightSummary: "Mucha luz o sol suave", wateringSummary: "Cada 10–14 días dejando secar la tierra",
            humiditySummary: "Baja", temperatureSummary: "10–28 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 12, baseAmountMilliliters: 120),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Dracaena angolensis", commonName: "Sansevieria cilíndrica",
            aliases: ["sansevieria cylindrica", "lanza africana"],
            lightSummary: "Desde poca luz hasta mucha luz", wateringSummary: "Muy escaso: cada 18–24 días",
            humiditySummary: "Baja", temperatureSummary: "12–30 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 20, baseAmountMilliliters: 110),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .low, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Portulacaria afra", commonName: "Árbol de la abundancia",
            aliases: ["portulacaria", "jade enano"],
            lightSummary: "Mucha luz o sol directo", wateringSummary: "Cada 12–16 días con drenaje rápido",
            humiditySummary: "Baja", temperatureSummary: "7–34 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 14, baseAmountMilliliters: 130),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Sempervivum tectorum", commonName: "Siempreviva",
            aliases: ["sempervivum", "siempreviva mayor"],
            lightSummary: "Sol directo pleno", wateringSummary: "Escaso: cada 14–20 días",
            humiditySummary: "Baja", temperatureSummary: "-10–35 °C (muy rústica)", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 16, baseAmountMilliliters: 80),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Agave americana", commonName: "Pita",
            aliases: ["agave", "maguey"],
            lightSummary: "Sol directo intenso", wateringSummary: "Muy escaso: cada 20–25 días",
            humiditySummary: "Baja", temperatureSummary: "-4–40 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 21, baseAmountMilliliters: 200),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Euphorbia trigona", commonName: "Árbol africano de leche",
            aliases: ["euphorbia", "cactus candelabro"],
            lightSummary: "Mucha luz o sol suave", wateringSummary: "Cada 14–18 días (cuidado con su savia)",
            humiditySummary: "Baja", temperatureSummary: "12–32 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 16, baseAmountMilliliters: 150),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Schlumbergera truncata", commonName: "Cactus de Navidad",
            aliases: ["schlumbergera", "santa teresita"],
            lightSummary: "Luz indirecta brillante", wateringSummary: "Cada 8–10 días sin encharcar",
            humiditySummary: "Media (50 %)", temperatureSummary: "14–24 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 9, baseAmountMilliliters: 140),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Mammillaria elongata", commonName: "Cactus dedos de dama",
            aliases: ["mammillaria"],
            lightSummary: "Sol directo o luz muy intensa", wateringSummary: "Muy escaso: cada 18–24 días",
            humiditySummary: "Baja", temperatureSummary: "6–36 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 20, baseAmountMilliliters: 60),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Echinocactus grusonii", commonName: "Asiento de suegra",
            aliases: ["cactus barril dorado", "echinocactus"],
            lightSummary: "Sol directo pleno", wateringSummary: "Muy escaso: cada 21–28 días",
            humiditySummary: "Baja", temperatureSummary: "4–38 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 24, baseAmountMilliliters: 90),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Hibiscus rosa-sinensis", commonName: "Hibisco",
            aliases: ["rosa de china", "hibiscus"],
            lightSummary: "Sol directo o mucha luz cálida", wateringSummary: "Cada 3–5 días en verano",
            humiditySummary: "Media", temperatureSummary: "10–35 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 4, baseAmountMilliliters: 340),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Hydrangea macrophylla", commonName: "Hortensia",
            aliases: ["hydrangea"],
            lightSummary: "Semisombra luminosa sin sol fuerte de tarde", wateringSummary: "Frecuente: cada 2–4 días con agua blanda",
            humiditySummary: "Alta (60 %)", temperatureSummary: "0–28 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 3, baseAmountMilliliters: 450),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Camellia japonica", commonName: "Camelia",
            aliases: ["camelia japonesa"],
            lightSummary: "Semisombra fresca", wateringSummary: "Cada 4–6 días con agua sin cal",
            humiditySummary: "Media-alta", temperatureSummary: "-2–26 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 5, baseAmountMilliliters: 360),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Gardenia jasminoides", commonName: "Gardenia",
            aliases: ["jazmín del cabo"],
            lightSummary: "Mucha luz indirecta o sol suave matinal", wateringSummary: "Cada 4–6 días con agua blanda",
            humiditySummary: "Alta (60 %)", temperatureSummary: "12–26 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 5, baseAmountMilliliters: 280),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Rhododendron simsii", commonName: "Azalea",
            aliases: ["azalea indica", "azalea de interior"],
            lightSummary: "Luz brillante fresca sin sol fuerte", wateringSummary: "Cada 4–5 días manteniendo humedad ligera",
            humiditySummary: "Alta (60 %)", temperatureSummary: "10–22 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 4, baseAmountMilliliters: 240),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Cyclamen persicum", commonName: "Ciclamen",
            aliases: ["violeta de los alpes", "cyclamen"],
            lightSummary: "Luz brillante en ambiente fresco", wateringSummary: "Cada 5–7 días por debajo sin mojar el bulbo",
            humiditySummary: "Media", temperatureSummary: "6–18 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 6, baseAmountMilliliters: 180),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Streptocarpus ionanthus", commonName: "Violeta africana",
            aliases: ["saintpaulia", "saintpaulia ionantha"],
            lightSummary: "Luz indirecta brillante", wateringSummary: "Cada 6–8 días por inmersión sin mojar hojas",
            humiditySummary: "Media-alta", temperatureSummary: "18–24 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 130),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Nerium oleander", commonName: "Adelfa",
            aliases: ["baladre", "laurel de flor"],
            lightSummary: "Sol directo pleno", wateringSummary: "Moderado: cada 6–8 días en maceta",
            humiditySummary: "Baja", temperatureSummary: "-2–40 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 400),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Wisteria sinensis", commonName: "Glicinia",
            aliases: ["wisteria", "flor de la pluma"],
            lightSummary: "Sol directo pleno", wateringSummary: "Cada 4–6 días en crecimiento",
            humiditySummary: "Media", temperatureSummary: "-10–35 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 5, baseAmountMilliliters: 500),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Passiflora caerulea", commonName: "Pasionaria",
            aliases: ["flor de la pasión", "passiflora"],
            lightSummary: "Sol directo o semisombra muy luminosa", wateringSummary: "Cada 4–6 días en verano",
            humiditySummary: "Media", temperatureSummary: "-2–34 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 5, baseAmountMilliliters: 340),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Trachelospermum jasminoides", commonName: "Falso jazmín",
            aliases: ["jazmín estrella", "traquelospermo"],
            lightSummary: "Sol directo o semisombra luminosa", wateringSummary: "Cada 5–7 días en temporada cálida",
            humiditySummary: "Media", temperatureSummary: "-5–36 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 6, baseAmountMilliliters: 320),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Lonicera japonica", commonName: "Madreselva",
            aliases: ["lonicera"],
            lightSummary: "Sol directo o semisombra", wateringSummary: "Cada 4–6 días en primavera-verano",
            humiditySummary: "Media", temperatureSummary: "-8–35 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 5, baseAmountMilliliters: 340),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Mandevilla sanderi", commonName: "Dipladenia",
            aliases: ["mandevilla", "jazmín brasileño"],
            lightSummary: "Sol directo suave o mucha luz", wateringSummary: "Cada 5–7 días sin encharcar",
            humiditySummary: "Media", temperatureSummary: "10–34 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 6, baseAmountMilliliters: 260),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Lantana camara", commonName: "Lantana",
            aliases: ["bandera española", "camara"],
            lightSummary: "Sol directo pleno", wateringSummary: "Cada 5–7 días; resiste sequía breve",
            humiditySummary: "Baja", temperatureSummary: "4–38 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 6, baseAmountMilliliters: 260),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Petunia hybrida", commonName: "Petunia",
            aliases: ["surfinia"],
            lightSummary: "Sol directo varias horas al día", wateringSummary: "Frecuente: cada 2–3 días en verano",
            humiditySummary: "Media", temperatureSummary: "8–32 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 3, baseAmountMilliliters: 220),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Impatiens walleriana", commonName: "Alegría de la casa",
            aliases: ["alegría del hogar", "impatiens"],
            lightSummary: "Semisombra o sombra luminosa", wateringSummary: "Frecuente: cada 3–4 días sin encharcar",
            humiditySummary: "Media-alta", temperatureSummary: "12–28 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 3, baseAmountMilliliters: 200),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Chrysanthemum morifolium", commonName: "Crisantemo",
            aliases: ["crisantemo de maceta"],
            lightSummary: "Mucha luz o sol suave", wateringSummary: "Cada 4–5 días manteniendo frescor",
            humiditySummary: "Media", temperatureSummary: "5–26 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 4, baseAmountMilliliters: 240),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Origanum vulgare", commonName: "Orégano",
            aliases: ["origanum"],
            lightSummary: "Sol directo pleno", wateringSummary: "Moderado: cada 6–8 días",
            humiditySummary: "Baja", temperatureSummary: "-5–34 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 180),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Coriandrum sativum", commonName: "Cilantro",
            aliases: ["culantro", "coriandro"],
            lightSummary: "Sol suave o semisombra luminosa", wateringSummary: "Frecuente: cada 3–4 días",
            humiditySummary: "Media", temperatureSummary: "10–26 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 3, baseAmountMilliliters: 180),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Laurus nobilis", commonName: "Laurel",
            aliases: ["laurel noble", "laurel de cocina"],
            lightSummary: "Sol directo o semisombra luminosa", wateringSummary: "Cada 7–10 días en maceta",
            humiditySummary: "Baja-media", temperatureSummary: "-4–36 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 8, baseAmountMilliliters: 380),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Ficus carica", commonName: "Higuera",
            aliases: ["higuera en maceta"],
            lightSummary: "Sol directo pleno", wateringSummary: "Cada 4–6 días en verano",
            humiditySummary: "Baja-media", temperatureSummary: "-5–38 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 5, baseAmountMilliliters: 550),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Punica granatum", commonName: "Granado enano",
            aliases: ["granado", "punica"],
            lightSummary: "Sol directo pleno", wateringSummary: "Cada 5–7 días en temporada cálida",
            humiditySummary: "Baja", temperatureSummary: "-5–38 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 6, baseAmountMilliliters: 420),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Fragaria ananassa", commonName: "Fresal",
            aliases: ["fresa", "fresas en maceta"],
            lightSummary: "Sol directo varias horas", wateringSummary: "Frecuente: cada 2–3 días sin mojar frutos",
            humiditySummary: "Media", temperatureSummary: "0–30 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 3, baseAmountMilliliters: 220),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Solanum lycopersicum", commonName: "Tomatera cherry",
            aliases: ["tomate", "tomatera"],
            lightSummary: "Sol directo pleno (mín. 6 horas)", wateringSummary: "Frecuente y regular: cada 2 días en verano",
            humiditySummary: "Media", temperatureSummary: "12–34 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 2, baseAmountMilliliters: 450),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Capsicum annuum", commonName: "Pimiento en maceta",
            aliases: ["pimiento", "guindilla", "chile"],
            lightSummary: "Sol directo pleno", wateringSummary: "Cada 2–3 días manteniendo frescor",
            humiditySummary: "Media", temperatureSummary: "14–34 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 3, baseAmountMilliliters: 320),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Stevia rebaudiana", commonName: "Stevia",
            aliases: ["estevia", "hoja dulce"],
            lightSummary: "Sol suave o mucha luz cálida", wateringSummary: "Frecuente: cada 3–4 días sin encharcar",
            humiditySummary: "Media", temperatureSummary: "10–30 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 3, baseAmountMilliliters: 200),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Melissa officinalis", commonName: "Melisa",
            aliases: ["toronjil", "hoja de limón"],
            lightSummary: "Sol suave o semisombra", wateringSummary: "Cada 3–5 días manteniendo frescor",
            humiditySummary: "Media", temperatureSummary: "0–30 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 4, baseAmountMilliliters: 220),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Aloysia citrodora", commonName: "Hierba luisa",
            aliases: ["cedrón", "maria luisa"],
            lightSummary: "Sol directo pleno", wateringSummary: "Cada 4–6 días en verano",
            humiditySummary: "Baja-media", temperatureSummary: "2–35 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 5, baseAmountMilliliters: 280),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Cymbopogon citratus", commonName: "Citronela",
            aliases: ["hierba limón", "lemongrass"],
            lightSummary: "Sol directo pleno", wateringSummary: "Cada 3–5 días en temporada cálida",
            humiditySummary: "Media", temperatureSummary: "10–35 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 4, baseAmountMilliliters: 300),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: true)
        ),
        PlantCatalogEntry(
            scientificName: "Cycas revoluta", commonName: "Cica",
            aliases: ["palma de sagú", "cicas"],
            lightSummary: "Sol directo o mucha luz", wateringSummary: "Cada 10–14 días con drenaje excelente",
            humiditySummary: "Baja-media", temperatureSummary: "0–36 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 12, baseAmountMilliliters: 320),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Bambusa vulgaris", commonName: "Bambú ornamental",
            aliases: ["bambú de terraza", "bambú"],
            lightSummary: "Sol suave o semisombra luminosa", wateringSummary: "Cada 3–5 días en maceta",
            humiditySummary: "Media-alta", temperatureSummary: "2–34 °C", toxicToPets: false,
            wateringProfile: WateringProfile(baseIntervalDays: 4, baseAmountMilliliters: 450),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .bright, toleratesDirectSun: true, coldSensitive: false)
        ),
        PlantCatalogEntry(
            scientificName: "Cordyline fruticosa", commonName: "Cordiline",
            aliases: ["drácena roja", "planta ti"],
            lightSummary: "Mucha luz indirecta brillante", wateringSummary: "Cada 6–8 días manteniendo humedad suave",
            humiditySummary: "Alta (60 %)", temperatureSummary: "16–28 °C", toxicToPets: true,
            wateringProfile: WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 260),
            environmentNeeds: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .bright, toleratesDirectSun: false, coldSensitive: true)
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
