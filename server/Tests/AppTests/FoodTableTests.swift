import Foundation
import Testing

@testable import App

/// `content/foods.json` says the same as the page it was made from. People read and check the page.
@Suite
struct FoodTableTests {
    @Test
    func everyFoodSaysWhatThePageSays() throws {
        let rows = try Row.all()
        let foods = try readContent("foods.json", in: contentFolder, as: [FoodFacts].self)
        #expect(rows.count == foods.count)

        let badges = try readContent("badges/badges.json", in: contentFolder, as: [Drawing].self)
        let names = Dictionary(uniqueKeysWithValues: badges.filter { $0.kind == "food" }.map { ($0.id, $0.name) })

        let facts = Dictionary(uniqueKeysWithValues: foods.map { ($0.name, $0) })
        for row in rows {
            let food = try #require(facts[row.name], "\(row.name)")
            #expect(food.group.rawValue == row.group.lowercased(), "\(row.name)")
            #expect(food.also ?? [] == row.also, "\(row.name)")
            #expect(food.badge.map { names[$0] ?? "no such badge" } ?? "" == row.badge, "\(row.name)")

            let nutrients = cell(.nutrients, of: food)
            let page = row.nutrients
                .replacing(", nothing else", with: "")
                .replacing(", the rest isn’t known", with: "")
            #expect(nutrients == page, "\(row.name)")
            #expect(cell(.vitamins, of: food) == row.vitamins, "\(row.name)")

            let isUnsure = row.nutrients == "Not used" || row.nutrients.contains("the rest isn’t known")
            #expect((food.unsure?.contains(.nutrients) == true) == isUnsure, "\(row.name)")
            #expect((food.unsure?.contains(.vitamins) == true) == (row.vitamins == "Not used"), "\(row.name)")

            let notes = row.notes.components(separatedBy: ". ")
                .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: ".")) }
            #expect((food.fat == .inside) == notes.contains("Fat inside the food"), "\(row.name)")
            #expect((food.fat == .youCanSee) == notes.contains("Fat you can see"), "\(row.name)")
            #expect((food.colour == .darkGreen) == notes.contains("Dark green"), "\(row.name)")
            #expect((food.colour == .orange) == notes.contains("Orange"), "\(row.name)")
        }
    }

    @Test
    func aSentenceHasAtMostFourDrawingsAndEachOnce() throws {
        let table = try FoodTable(folder: contentFolder)
        #expect(table.drawings(of: ["noodles", "beef", "pasta", "egg", "bok-choy"]) == ["noodles", "meat", "eggs", "leafy-greens"])
        #expect(table.drawings(of: ["rice", "tofu", "spinach", "egg", "chicken"]) == ["rice", "tofu", "leafy-greens", "eggs"])
        // Pizza has no drawing, and nobody knows the other one.
        #expect(table.drawings(of: ["pizza", "a-food-we-dont-know", "tea"]) == ["tea"])
        #expect(table.drawings(of: []).isEmpty)
    }

    private struct Drawing: Decodable {
        var id: String
        var name: String
        var kind: String
    }

    /// Writes a cell the way the page does: what it brings a lot of in bold, then the rest.
    private func cell(_ column: FoodFacts.Column, of food: FoodFacts) -> String {
        let lots = (food.aLot ?? []).filter { $0.column == column }.map { "**\(name(of: $0))**" }
        let some = (food.some ?? []).filter { $0.column == column }.map { name(of: $0) }
        return lots.isEmpty && some.isEmpty ? "Not used" : (lots + some).joined(separator: ", ")
    }

    private func name(of nutrient: FoodFacts.Nutrient) -> String {
        switch nutrient {
        case .hemeIron: "Iron (heme)"
        case .nonhemeIron: "Iron (nonheme)"
        case .addedBackIron, .addedBackBVitamins: nutrient.rawValue
        case _ where nutrient.column == .nutrients: nutrient.rawValue
        default: nutrient.rawValue.prefix(1).uppercased() + nutrient.rawValue.dropFirst()
        }
    }

    /// One line of the tables in `content/food-almanac/foods.md`.
    private struct Row {
        var group: String
        var name: String
        var also: [String]
        var nutrients: String
        var vitamins: String
        var badge: String
        var notes: String

        static func all() throws -> [Row] {
            let file = contentFolder.appending(path: "food-almanac/foods.md")
            var rows: [Row] = []
            var group: String?
            for line in try String(contentsOf: file, encoding: .utf8).split(separator: "\n") {
                if line.hasPrefix("## ") {
                    // The heading of a table ends in how many foods it has: "Grains, 32".
                    group = line.firstMatch(of: /^## (.+), \d+$/).map { String($0.output.1) }
                }
                guard let group, line.hasPrefix("|") else { continue }
                let cells = line.dropFirst().dropLast().split(separator: "|", omittingEmptySubsequences: false)
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                guard cells.count == 6, cells[0] != "Food", cells[0] != "---" else { continue }
                rows.append(
                    Row(
                        group: group, name: cells[0],
                        also: cells[1].isEmpty ? [] : cells[1].components(separatedBy: ", "),
                        nutrients: cells[2], vitamins: cells[3], badge: cells[4], notes: cells[5]
                    )
                )
            }
            return rows
        }
    }
}
