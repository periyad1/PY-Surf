//
//  Language.swift
//  PY-Surf
//
//  Dua bahasa: Indonesia & English (seperti PY-Sys).
//  Pakai tr("teks Indonesia", "English text") untuk setiap teks yang terlihat pengguna.
//  Karena Language bersifat @Observable, tampilan langsung berganti bahasa tanpa restart.
//

import Foundation
import Observation

@MainActor
@Observable
final class Language {
    static let shared = Language()

    enum Choice: String, CaseIterable, Identifiable {
        case system
        case indonesian = "id"
        case english = "en"

        var id: String { rawValue }

        var title: String {
            switch self {
            case .system: return "Ikuti Sistem / System"
            case .indonesian: return "Bahasa Indonesia"
            case .english: return "English"
            }
        }
    }

    var choice: Choice {
        didSet { UserDefaults.standard.set(choice.rawValue, forKey: "language") }
    }

    var isIndonesian: Bool {
        switch choice {
        case .indonesian: return true
        case .english: return false
        case .system: return Locale.preferredLanguages.first?.lowercased().hasPrefix("id") ?? false
        }
    }

    /// Kode bahasa untuk halaman HTML (atribut lang).
    var code: String { isIndonesian ? "id" : "en" }

    private init() {
        let saved = UserDefaults.standard.string(forKey: "language") ?? ""
        choice = Choice(rawValue: saved) ?? .system
    }
}

/// Teks sesuai bahasa yang dipilih.
@MainActor
func tr(_ indonesian: String, _ english: String) -> String {
    Language.shared.isIndonesian ? indonesian : english
}
