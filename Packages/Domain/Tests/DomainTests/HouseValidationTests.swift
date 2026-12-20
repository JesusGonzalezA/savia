import Testing
@testable import Domain

@Suite("@REQ-002 Reglas de los datos de la casa")
struct HouseValidationTests {
    private func madridLocation() throws -> ApproximateLocation {
        try ApproximateLocation(exactLatitude: 40.41678, exactLongitude: -3.70379, zoneLabel: "Madrid")
    }

    @Test("El nombre de la casa es obligatorio")
    func nameIsRequired() throws {
        let location = try madridLocation()
        for invalidName in ["", "   ", "\n\t "] {
            #expect(throws: HouseValidationError.emptyName) {
                try House(name: invalidName, location: location)
            }
        }
    }

    @Test("Los espacios sobrantes del nombre se eliminan")
    func trimsWhitespace() throws {
        let house = try House(name: "   Mi piso   ", location: try madridLocation())
        #expect(house.name == "Mi piso")
    }

    @Test("El nombre de la casa tiene un máximo de 40 caracteres")
    func enforcesMaxLength() throws {
        let location = try madridLocation()
        let exact40 = String(repeating: "a", count: 40)
        let house = try House(name: exact40, location: location)
        #expect(house.name.count == 40)

        let tooLong = String(repeating: "a", count: 41)
        #expect(throws: HouseValidationError.nameTooLong(max: 40)) {
            try House(name: tooLong, location: location)
        }
    }

    @Test("Solo hay una casa por ahora en el repositorio")
    func allowsOnlyOneHouse() async throws {
        let repo = InMemoryGardenRepository()
        let location = try madridLocation()
        let first = try House(name: "Mi piso", location: location)
        try await repo.createHouse(first)

        let second = try House(name: "Casa del pueblo", location: location)
        await #expect(throws: HouseValidationError.houseAlreadyExists) {
            try await repo.createHouse(second)
        }

        let stored = await repo.fetchHouse()
        #expect(stored?.name == "Mi piso")
    }
}
