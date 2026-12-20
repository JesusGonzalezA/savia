import Foundation
import Testing
@testable import Domain

@Suite("@REQ-044 @REQ-023 @REQ-050 Reglas de plantas y gestión en estancias")
struct PlantDomainTests {
    private func setupRepoWithTwoRooms() async throws -> (InMemoryGardenRepository, Room, Room) {
        let repo = InMemoryGardenRepository()
        let location = try ApproximateLocation(exactLatitude: 40.42, exactLongitude: -3.70, zoneLabel: "Madrid")
        try await repo.createHouse(try House(name: "Mi piso", location: location))
        let salon = try Room(name: "Salón", placement: .indoor, lightLevel: .bright)
        let terraza = try Room(name: "Terraza", placement: .outdoor, lightLevel: .directSun)
        try await repo.addRoom(salon)
        try await repo.addRoom(terraza)
        return (repo, salon, terraza)
    }

    @Test("Apodo, nombre común o especie según disponibilidad")
    func displayNameFallbackHierarchy() throws {
        let roomID = UUID()
        let monstera = try Plant(
            species: try Species(scientificName: "Monstera deliciosa", commonName: "Costilla de Adán"),
            nickname: "Monsti",
            roomID: roomID
        )
        #expect(monstera.baseDisplayName == "Monsti")

        let romero = try Plant(
            species: try Species(scientificName: "Salvia rosmarinus", commonName: "Romero"),
            nickname: nil,
            roomID: roomID
        )
        #expect(romero.baseDisplayName == "Romero")

        let ctenanthe = try Plant(
            species: try Species(scientificName: "Ctenanthe burle-marxii", commonName: nil),
            nickname: "   ",
            roomID: roomID
        )
        #expect(ctenanthe.baseDisplayName == "Ctenanthe burle-marxii")
    }

    @Test("Dos plantas de la misma especie sin apodo en la misma estancia se distinguen")
    func disambiguatesDuplicatePlantsInSameRoom() throws {
        let roomID = UUID()
        let potusSpecies = try Species(scientificName: "Epipremnum aureum", commonName: "Potus")
        let p1 = try Plant(species: potusSpecies, roomID: roomID)
        let p2 = try Plant(species: potusSpecies, roomID: roomID)

        let names = PlantCatalog.displayNames(for: [p1, p2])
        #expect(names[p1.id] == "Potus")
        #expect(names[p2.id] == "Potus 2")
    }

    @Test("El apodo tiene un máximo de 30 caracteres")
    func enforcesNicknameMaxLength() throws {
        let roomID = UUID()
        let species = try Species(scientificName: "Monstera deliciosa")
        let tooLong = String(repeating: "m", count: 31)
        #expect(throws: PlantValidationError.nicknameTooLong(max: 30)) {
            try Plant(species: species, nickname: tooLong, roomID: roomID)
        }
    }

    @Test("Al borrar una estancia con plantas se pueden mover a otra o borrar")
    func deletingRoomCanMoveOrDeletePlants() async throws {
        let (repo, salon, terraza) = try await setupRepoWithTwoRooms()
        let p1 = try Plant(species: try Species(scientificName: "Monstera deliciosa"), roomID: salon.id)
        try await repo.addPlant(p1)

        try await repo.deleteRoom(id: salon.id, strategy: .movePlants(toRoom: terraza.id))
        let movedPlants = await repo.fetchPlants(inRoom: terraza.id)
        #expect(movedPlants.count == 1)
        #expect(movedPlants.first?.id == p1.id)

        try await repo.deleteRoom(id: terraza.id, strategy: .deletePlants)
        let remaining = await repo.fetchPlants()
        #expect(remaining.isEmpty)
    }

    @Test("Buscar planta por apodo, nombre común o científico sin distinguir tildes")
    func searchMatchesNicknameCommonOrScientific() throws {
        let roomID = UUID()
        let moni = try Plant(
            species: try Species(scientificName: "Monstera deliciosa", commonName: "Costilla de Adán"),
            nickname: "Moni",
            roomID: roomID
        )
        let romero = try Plant(
            species: try Species(scientificName: "Salvia rosmarinus", commonName: "Romero"),
            roomID: roomID
        )

        #expect(PlantCatalog.search([moni, romero], query: "adan").map(\.id) == [moni.id])
        #expect(PlantCatalog.search([moni, romero], query: "ROSMARINUS").map(\.id) == [romero.id])
        #expect(PlantCatalog.search([moni, romero], query: "moni").map(\.id) == [moni.id])
    }

    @Test("Editar una planta actualiza apodo, especie y foto, y rechaza planta inexistente (@REQ-046)")
    func updatePlantChangesFieldsAndValidatesExistence() async throws {
        let (repo, salon, _) = try await setupRepoWithTwoRooms()
        let initialPhoto = Data([0xFF, 0xD8, 0x01, 0xFF, 0xD9])
        let original = try Plant(
            species: try Species(scientificName: "Monstera deliciosa", commonName: "Costilla de Adán"),
            nickname: "Monsti",
            roomID: salon.id,
            photoData: initialPhoto
        )
        try await repo.addPlant(original)

        var updated = original
        updated.nickname = "Costilla"
        updated.species = try Species(scientificName: "Monstera adansonii", commonName: "Monstera monkey")
        updated.photoData = Data([0xFF, 0xD8, 0x02, 0xFF, 0xD9])
        try await repo.updatePlant(updated)

        let stored = try #require(await repo.fetchPlants(inRoom: salon.id).first)
        #expect(stored.nickname == "Costilla")
        #expect(stored.species.scientificName == "Monstera adansonii")
        #expect(stored.photoData == updated.photoData)

        let ghost = try Plant(species: try Species(scientificName: "Ficus lyrata"), roomID: salon.id)
        await #expect(throws: PlantValidationError.plantNotFound) {
            try await repo.updatePlant(ghost)
        }
    }
}
