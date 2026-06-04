import Foundation

struct Constellation {
    let name: String
    /// Pairs of star names (must match stars.json) joined by a line.
    let segments: [(String, String)]
}

/// Stick figures built only from stars present in the bundled catalog.
enum Constellations {
    static let all: [Constellation] = [
        Constellation(name: "Orion", segments: [
            ("Betelgeuse", "Bellatrix"),
            ("Bellatrix", "Mintaka"),
            ("Betelgeuse", "Alnitak"),
            ("Mintaka", "Alnilam"), ("Alnilam", "Alnitak"),
            ("Mintaka", "Rigel"),
            ("Alnitak", "Saiph"),
            ("Saiph", "Rigel"),
        ]),
        Constellation(name: "Ursa Major", segments: [
            ("Alkaid", "Mizar"), ("Mizar", "Alioth"), ("Alioth", "Megrez"),
            ("Megrez", "Phecda"), ("Phecda", "Merak"), ("Merak", "Dubhe"),
            ("Dubhe", "Megrez"),
        ]),
        Constellation(name: "Cassiopeia", segments: [
            ("Caph", "Schedar"),
            ("Schedar", "Gamma Cassiopeiae"),
            ("Gamma Cassiopeiae", "Ruchbah"),
            ("Ruchbah", "Segin"),
        ]),
        Constellation(name: "Crux", segments: [
            ("Gacrux", "Acrux"),
            ("Mimosa", "Delta Crucis"),
        ]),
        Constellation(name: "Leo", segments: [
            ("Regulus", "Algieba"), ("Algieba", "Zosma"),
            ("Zosma", "Denebola"), ("Denebola", "Chertan"),
            ("Chertan", "Regulus"),
        ]),
        Constellation(name: "Scorpius", segments: [
            ("Acrab", "Dschubba"), ("Dschubba", "Antares"),
            ("Antares", "Larawag"), ("Larawag", "Sargas"),
            ("Sargas", "Shaula"),
        ]),
        Constellation(name: "Cygnus", segments: [
            ("Deneb", "Sadr"), ("Sadr", "Albireo"),
            ("Aljanah", "Sadr"), ("Sadr", "Delta Cygni"),
        ]),
        Constellation(name: "Canis Major", segments: [
            ("Sirius", "Mirzam"), ("Sirius", "Wezen"),
            ("Wezen", "Adhara"), ("Wezen", "Aludra"),
        ]),
        Constellation(name: "Gemini", segments: [
            ("Castor", "Pollux"), ("Pollux", "Alhena"),
            ("Castor", "Mebsuta"),
        ]),
    ]
}
