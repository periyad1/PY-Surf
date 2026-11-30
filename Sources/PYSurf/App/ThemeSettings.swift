//
//  ThemeSettings.swift
//  PY-Surf
//
//  Tema tampilan: mode terang/gelap, latar bawaan (gradien), atau gambar sendiri.
//  Latar tema tampil di belakang baris tab dan di halaman Tab Baru.
//  Gambar pilihan pengguna disalin ke folder data PY-Surf, jadi tetap ada walau
//  berkas aslinya dipindah.
//

import AppKit
import Observation
import SwiftUI
import UniformTypeIdentifiers

@MainActor
@Observable
final class ThemeSettings {
    enum Appearance: String, CaseIterable, Identifiable {
        case system, light, dark
        var id: String { rawValue }

        @MainActor var title: String {
            switch self {
            case .system: return tr("Ikuti Sistem", "Match System")
            case .light: return tr("Terang", "Light")
            case .dark: return tr("Gelap", "Dark")
            }
        }
    }

    enum Background: String, CaseIterable, Identifiable {
        case plain, ocean, sunset, forest, night, image
        var id: String { rawValue }

        @MainActor var title: String {
            switch self {
            case .plain: return tr("Polos", "Plain")
            case .ocean: return tr("Laut", "Ocean")
            case .sunset: return tr("Senja", "Sunset")
            case .forest: return tr("Hutan", "Forest")
            case .night: return tr("Malam", "Night")
            case .image: return tr("Gambar Sendiri", "Custom Image")
            }
        }

        var colors: [Color] {
            switch self {
            case .plain, .image: return []
            case .ocean: return [Color(hex: "#0b4f9c"), Color(hex: "#3fa7d6"), Color(hex: "#2ec4b6")]
            case .sunset: return [Color(hex: "#ff7e5f"), Color(hex: "#feb47b"), Color(hex: "#d76d77")]
            case .forest: return [Color(hex: "#134e5e"), Color(hex: "#3a7d44"), Color(hex: "#71b280")]
            case .night: return [Color(hex: "#0a2540"), Color(hex: "#24305e"), Color(hex: "#3a1c71")]
            }
        }
    }

    private enum Keys {
        static let appearance = "themeAppearance"
        static let background = "themeBackground"
    }

    var appearance: Appearance {
        didSet {
            UserDefaults.standard.set(appearance.rawValue, forKey: Keys.appearance)
            applyAppearance()
        }
    }

    var background: Background {
        didSet { UserDefaults.standard.set(background.rawValue, forKey: Keys.background) }
    }

    /// Gambar tema (jika latar = Gambar Sendiri dan gambarnya ada).
    private(set) var image: NSImage?

    @ObservationIgnored private let imageURL = StorageLocation.file("theme-image")

    init() {
        let defaults = UserDefaults.standard
        appearance = Appearance(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system
        background = Background(rawValue: defaults.string(forKey: Keys.background) ?? "") ?? .plain
        image = NSImage(contentsOf: imageURL)
        if background == .image, image == nil { background = .plain }
    }

    /// Ada latar bergambar/berwarna (bukan polos)?
    var hasBackground: Bool {
        background == .image ? image != nil : background != .plain
    }

    func applyAppearance() {
        switch appearance {
        case .system: NSApp.appearance = nil
        case .light: NSApp.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }

    /// Pilih gambar dari Mac sebagai tema.
    func chooseImage() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.image]
        panel.prompt = tr("Pakai sebagai Tema", "Use as Theme")
        panel.message = tr("Pilih gambar untuk latar baris tab dan halaman Tab Baru. Gambar lebar (mis. 2560×1440) paling bagus.",
                           "Choose an image for the tab bar and New Tab page background. Wide images (e.g. 2560×1440) look best.")
        guard panel.runModal() == .OK, let url = panel.url,
              let data = try? Data(contentsOf: url), let picked = NSImage(data: data) else { return }
        try? data.write(to: imageURL, options: .atomic)
        image = picked
        background = .image
    }

    func removeImage() {
        try? FileManager.default.removeItem(at: imageURL)
        image = nil
        if background == .image { background = .plain }
    }
}

/// Latar tema (gradien atau gambar), dipakai baris tab & halaman Tab Baru.
struct ThemeBackdrop: View {
    var theme: ThemeSettings

    var body: some View {
        switch theme.background {
        case .plain:
            Color.clear
        case .image:
            if let image = theme.image {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Color.clear
            }
        default:
            LinearGradient(colors: theme.background.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}
