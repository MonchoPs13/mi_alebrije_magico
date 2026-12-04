import Foundation
import Testing

@testable import AlebrijeCore

/// One way to break the sample catalog, and where the error must be reported.
struct Breakage: Sendable, CustomTestStringConvertible {
    let name: String
    let path: String
    let apply: @Sendable (inout JSONValue) -> Void

    var testDescription: String { name }
}

@Suite("Catalog validation")
struct CatalogValidationTests {
    static let breakages: [Breakage] = [
        Breakage(name: "future schema version", path: "schemaVersion") { $0["schemaVersion"] = .number(2) },
        Breakage(name: "duplicate ID across lists", path: "colors[head_jaguar]") {
            $0.append(.object(["id": .string("head_jaguar"), "hex": .string("#000000")]), to: "colors")
        },
        Breakage(name: "ID with unsafe characters", path: "patterns[Pattern-X]") {
            $0.append(.object(["id": .string("Pattern-X")]), to: "patterns")
        },
        Breakage(name: "missing default", path: "defaults.tail") { $0["defaults"]?["tail"] = nil },
        Breakage(name: "unknown default", path: "defaults.head") { $0["defaults"]?["head"] = .string("head_nope") },
        Breakage(name: "default from the wrong slot", path: "defaults.head") {
            $0["defaults"]?["head"] = .string("body_felino")
        },
        Breakage(name: "no regions", path: "parts[head_xolo].regions") {
            $0.editPart("head_xolo") { $0["regions"] = .array([]) }
        },
        Breakage(name: "five regions", path: "parts[head_xolo].regions") {
            $0.editPart("head_xolo") { $0["regions"] = .array(["a", "b", "c", "d", "e"].map(JSONValue.string)) }
        },
        Breakage(name: "region name with a dot", path: "parts[head_xolo].regions") {
            $0.editPart("head_xolo") { $0["regions"] = .array([.string("ear.left")]) }
        },
        Breakage(name: "region listed twice", path: "parts[head_xolo].regions") {
            $0.editPart("head_xolo") { $0["regions"] = .array([.string("base"), .string("base")]) }
        },
        Breakage(name: "head without attach point", path: "parts[head_xolo].attach") {
            $0.editPart("head_xolo") { $0["attach"] = nil }
        },
        Breakage(name: "attach point off the artboard", path: "parts[head_xolo].attach") {
            $0.editPart("head_xolo") { $0["attach"] = .point(1.2, 0.5) }
        },
        Breakage(name: "pivot off the artboard", path: "parts[wings_monarca].pivot") {
            $0.editPart("wings_monarca") { $0["pivot"] = .point(0.5, -0.1) }
        },
        Breakage(name: "head with pose variants", path: "parts[head_xolo].variants") {
            $0.editPart("head_xolo") { $0["variants"] = .object([:]) }
        },
        Breakage(name: "tail with zOrder", path: "parts[tail_dragon].zOrder") {
            $0.editPart("tail_dragon") { $0["zOrder"] = .array([]) }
        },
        Breakage(name: "body without variants", path: "parts[body_ave].variants") {
            $0.editPart("body_ave") { $0["variants"] = nil }
        },
        Breakage(name: "body missing a pose", path: "parts[body_ave].variants.sitting") {
            $0.editPart("body_ave") { $0["variants"]?["sitting"] = nil }
        },
        Breakage(name: "missing anchor", path: "parts[body_felino].variants.flying.anchors.wings") {
            $0.editPart("body_felino") { $0["variants"]?["flying"]?["anchors"]?["wings"] = nil }
        },
        Breakage(name: "anchor off the artboard", path: "parts[body_felino].variants.standing.anchors.head") {
            $0.editPart("body_felino") { $0["variants"]?["standing"]?["anchors"]?["head"] = .point(0.5, 1.5) }
        },
        Breakage(name: "body anchored to itself", path: "parts[body_felino].variants.standing.anchors.body") {
            $0.editPart("body_felino") { $0["variants"]?["standing"]?["anchors"]?["body"] = .point(0.5, 0.5) }
        },
        Breakage(name: "body adjusted relative to itself", path: "parts[body_felino].variants.sitting.attachments.body")
        {
            $0.editPart("body_felino") {
                $0["variants"]?["sitting"]?["attachments"]?["body"] = .object(["rotation": .number(0.1)])
            }
        },
        Breakage(name: "invalid variant asset name", path: "parts[body_ave].variants.flying.asset") {
            $0.editPart("body_ave") { $0["variants"]?["flying"]?["asset"] = .string("Body Ave") }
        },
        Breakage(name: "decalTransform that can't be inverted", path: "parts[body_ave].variants.sitting.decalTransform")
        {
            $0.editPart("body_ave") {
                $0["variants"]?["sitting"]?["decalTransform"] = .array([0, 0, 0, 0, 0, 0].map(JSONValue.number))
            }
        },
        Breakage(name: "zOrder that isn't all four slots", path: "parts[body_ave].zOrder") {
            $0.editPart("body_ave") {
                $0["zOrder"] = .array([.string("tail"), .string("body"), .string("tail"), .string("head")])
            }
        },
        Breakage(name: "body with an attach point", path: "parts[body_ave].attach") {
            $0.editPart("body_ave") { $0["attach"] = .point(0.5, 0.5) }
        },
        Breakage(name: "bad hex color", path: "colors[color_turquesa].hex") {
            guard case .array(var colors)? = $0["colors"] else { return }
            colors[2]["hex"] = .string("#1FB5B")
            $0["colors"] = .array(colors)
        },
        Breakage(name: "shine the renderer can't draw", path: "shines[glitter]") {
            $0.append(.object(["id": .string("glitter")]), to: "shines")
        },
        Breakage(name: "no scenes", path: "scenes") { $0["scenes"] = .array([]) },
        Breakage(name: "no facts", path: "facts") { $0["facts"] = .array([]) },
        Breakage(name: "blank fact key", path: "facts[1]") { $0["facts"]?[1] = .string(" ") },
        Breakage(name: "random name too long", path: "randomNames[0]") {
            $0["randomNames"]?[0] = .string("Quetzalcóatlcito")
        },
        Breakage(name: "no tail parts", path: "parts") {
            guard case .array(let parts)? = $0["parts"] else { return }
            $0["parts"] = .array(parts.filter { $0["category"] != .string("tail") })
        },
    ]

    @Test("Each broken catalog is rejected with an error at the right place", arguments: breakages)
    func rejects(breakage: Breakage) throws {
        var json = try CatalogFixture.sampleJSON()
        breakage.apply(&json)
        let data = try CatalogFixture.data(json)

        let errors = Catalog.lint(data).filter { $0.severity == .error }
        #expect(errors.contains { $0.path == breakage.path }, "errors: \(errors)")

        #expect {
            try Catalog.decode(data)
        } throws: { error in
            guard case CatalogError.invalid(let issues) = error else { return false }
            return issues.contains { $0.path == breakage.path } && issues.allSatisfy { $0.severity == .error }
        }
    }

    @Test("The sample catalog has no errors")
    func sampleIsValid() throws {
        let issues = Catalog.lint(try Fixture.data("catalog.sample.json"))
        #expect(issues.allSatisfy { $0.severity == .warning }, "\(issues)")
    }

    @Test("A pivot on a head is only a warning")
    func headPivotWarning() throws {
        var json = try CatalogFixture.sampleJSON()
        json.editPart("head_xolo") { $0["pivot"] = .point(0.5, 0.5) }
        let catalog = try Catalog.decode(try CatalogFixture.data(json))
        #expect(catalog.validate().contains { $0.path == "parts[head_xolo].pivot" && $0.severity == .warning })
    }

    @Test("Issues print as \"severity: path: message\"")
    func issueDescription() {
        let issue = CatalogIssue(.error, at: "defaults.head", "missing")
        #expect(issue.description == "error: defaults.head: missing")
    }
}
