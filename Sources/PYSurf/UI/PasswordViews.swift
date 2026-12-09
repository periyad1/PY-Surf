//
//  PasswordViews.swift
//  PY-Surf
//
//  Tampilan kata sandi (1.2): banner "Simpan kata sandi?", tombol 🔑 di address bar
//  untuk mengisi form login, dan tab Pengaturan → Kata Sandi.
//

import AppKit
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Banner simpan

struct PasswordOfferBanner: View {
    let manager: TabManager
    let offer: PasswordOffer
    @State private var username: String

    init(manager: TabManager, offer: PasswordOffer) {
        self.manager = manager
        self.offer = offer
        _username = State(initialValue: offer.username)
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "key.fill")
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)

            Text(offer.isUpdate
                 ? tr("Perbarui kata sandi tersimpan untuk \(offer.host)?", "Update the saved password for \(offer.host)?")
                 : tr("Simpan kata sandi untuk \(offer.host)?", "Save the password for \(offer.host)?"))
                .font(.callout.bold())
                .lineLimit(1)

            TextField(tr("Nama pengguna", "Username"), text: $username)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 220)
                .disabled(offer.isUpdate)

            Spacer()

            if !offer.isUpdate {
                Button(tr("Jangan untuk situs ini", "Never for this site")) { manager.neverSavePasswords() }
                    .buttonStyle(.borderless)
            }
            Button(tr("Tidak sekarang", "Not now")) { manager.dismissPasswordOffer() }
            Button(offer.isUpdate ? tr("Perbarui", "Update") : tr("Simpan", "Save")) {
                manager.acceptPasswordOffer(username: username.trimmingCharacters(in: .whitespaces))
            }
            .buttonStyle(.borderedProminent)
        }
        .controlSize(.small)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.accentColor.opacity(0.1))
    }
}

// MARK: - Tombol 🔑 di address bar

struct PasswordFillButton: View {
    let manager: TabManager
    @State private var showList = false

    var body: some View {
        let logins = manager.loginsForSelectedTab
        Button {
            if logins.count == 1, let login = logins.first {
                manager.fillLogin(login)
            } else {
                showList.toggle()
            }
        } label: {
            Image(systemName: "key.fill")
                .foregroundStyle(Color.accentColor)
        }
        .buttonStyle(.borderless)
        .focusable(false)
        .help(logins.count == 1
              ? tr("Isi kata sandi tersimpan untuk \(logins[0].username) (⌥⌘A)", "Fill in the saved password for \(logins[0].username) (⌥⌘A)")
              : tr("Pilih akun tersimpan untuk diisi (⌥⌘A)", "Choose a saved account to fill in (⌥⌘A)"))
        .accessibilityLabel(tr("Isi kata sandi", "Fill in password"))
        .contextMenu {
            ForEach(logins) { login in
                Button(login.username.isEmpty ? login.host : "\(login.username) — \(login.host)") { manager.fillLogin(login) }
            }
            Divider()
            Button(tr("Kelola Kata Sandi…", "Manage Passwords…")) { SettingsWindow.open(.passwords) }
        }
        .popover(isPresented: $showList, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text(tr("Isi dengan akun:", "Fill in with account:"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 4)
                ForEach(logins) { login in
                    Button {
                        showList = false
                        manager.fillLogin(login)
                    } label: {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(login.username.isEmpty ? tr("(tanpa nama pengguna)", "(no username)") : login.username)
                            Text(login.host).font(.caption).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical, 3)
                }
                Divider().padding(.vertical, 4)
                Button(tr("Kelola Kata Sandi…", "Manage Passwords…")) {
                    showList = false
                    SettingsWindow.open(.passwords)
                }
                .buttonStyle(.borderless)
            }
            .padding(12)
            .frame(minWidth: 240)
        }
        .onChange(of: manager.passwordMenuRequest) {
            showList = true
        }
    }
}

// MARK: - Pengaturan → Kata Sandi

struct PasswordSettings: View {
    let store: PasswordStore
    @State private var search = ""
    @State private var revealed: [UUID: String] = [:]
    @State private var copiedID: UUID?

    private var filtered: [SavedLogin] {
        let query = search.trimmingCharacters(in: .whitespaces).lowercased()
        guard !query.isEmpty else { return store.logins }
        return store.logins.filter { $0.host.contains(query) || $0.username.lowercased().contains(query) }
    }

    var body: some View {
        @Bindable var store = store
        VStack(alignment: .leading, spacing: 10) {
            Toggle(tr("Tawarkan menyimpan kata sandi setelah login", "Offer to save passwords after signing in"), isOn: $store.offerToSave)
            Picker(tr("Isi otomatis", "Autofill"), selection: $store.fillMode) {
                Text(tr("Saat kotak login diklik (disarankan)", "When a sign-in field is clicked (recommended)")).tag(PasswordStore.FillMode.onFocus)
                Text(tr("Hanya lewat tombol 🔑 / ⌥⌘A", "Only with the 🔑 button / ⌥⌘A")).tag(PasswordStore.FillMode.button)
                Text(tr("Langsung saat halaman login terbuka", "As soon as a sign-in page opens")).tag(PasswordStore.FillMode.onLoad)
            }
            if store.fillMode == .onLoad {
                Text(tr("Kurang aman: hanya untuk situs dengan satu akun tersimpan, dan Touch ID bisa muncul setiap kali halaman login terbuka.",
                        "Less safe: only for sites with one saved account, and Touch ID may appear every time a sign-in page opens."))
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            Toggle(tr("Minta Touch ID / kata sandi Mac sebelum mengisi", "Ask for Touch ID / Mac password before filling in"), isOn: $store.requireAuthentication)
            Text(tr("Kata sandi disimpan terenkripsi di Keychain Mac ini, tidak dikirim ke mana pun, dan tidak ikut file cadangan PY-Surf. Tidak disinkronkan ke iPhone.",
                    "Passwords are stored encrypted in this Mac's Keychain, never sent anywhere, and not included in PY-Surf backups. They don't sync to iPhone."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                TextField(tr("Cari situs atau nama pengguna", "Search sites or usernames"), text: $search)
                    .textFieldStyle(.roundedBorder)
                Text(tr("\(store.logins.count) akun", "\(store.logins.count) accounts"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            List {
                if filtered.isEmpty {
                    Text(store.logins.isEmpty
                         ? tr("Belum ada kata sandi. Login ke sebuah situs lalu pilih Simpan, atau impor CSV dari Google/Chrome/Passwords.",
                              "No passwords yet. Sign in to a site and choose Save, or import a CSV from Google/Chrome/Passwords.")
                         : tr("Tidak ditemukan.", "Nothing found."))
                        .foregroundStyle(.secondary)
                }
                ForEach(filtered) { login in
                    row(login)
                }
            }
            .frame(height: 220)

            HStack {
                Button(tr("Impor CSV…", "Import CSV…")) { importCSV() }
                Button(tr("Ekspor CSV…", "Export CSV…")) { Task { await exportCSV() } }
                    .disabled(store.logins.isEmpty)
                Spacer()
            }

            if !store.neverSave.isEmpty {
                Divider()
                Text(tr("Tidak pernah disimpan untuk:", "Never saved for:"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(store.neverSave, id: \.self) { host in
                    HStack {
                        Text(host)
                        Spacer()
                        Button(tr("Hapus", "Remove")) { store.removeNeverSave(host) }
                            .buttonStyle(.borderless)
                    }
                    .font(.callout)
                }
            }
        }
        .padding(20)
    }

    private func row(_ login: SavedLogin) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(login.host).font(.callout.bold())
                Text(login.username.isEmpty ? tr("(tanpa nama pengguna)", "(no username)") : login.username)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let password = revealed[login.id] {
                    Text(password)
                        .font(.caption.monospaced())
                        .textSelection(.enabled)
                }
            }
            Spacer()
            Button {
                if revealed[login.id] != nil {
                    revealed[login.id] = nil
                } else {
                    Task {
                        if let password = await store.password(for: login, reason: tr("menampilkan kata sandi", "show the password")) {
                            revealed[login.id] = password
                        }
                    }
                }
            } label: {
                Image(systemName: revealed[login.id] != nil ? "eye.slash" : "eye")
            }
            .help(tr("Tampilkan / sembunyikan kata sandi", "Show / hide password"))

            Button {
                Task {
                    guard let password = await store.password(for: login, reason: tr("menyalin kata sandi", "copy the password")) else { return }
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(password, forType: .string)
                    copiedID = login.id
                    // Bersihkan clipboard setelah 60 detik bila isinya masih kata sandi ini.
                    let change = NSPasteboard.general.changeCount
                    try? await Task.sleep(for: .seconds(60))
                    if NSPasteboard.general.changeCount == change { NSPasteboard.general.clearContents() }
                    if copiedID == login.id { copiedID = nil }
                }
            } label: {
                Image(systemName: copiedID == login.id ? "checkmark" : "doc.on.doc")
            }
            .help(tr("Salin kata sandi (clipboard dibersihkan setelah 60 detik)", "Copy password (clipboard cleared after 60 seconds)"))

            Button(role: .destructive) {
                confirmDelete(login)
            } label: {
                Image(systemName: "trash")
            }
            .help(tr("Hapus", "Delete"))
        }
        .buttonStyle(.borderless)
    }

    private func confirmDelete(_ login: SavedLogin) {
        let alert = NSAlert()
        alert.messageText = tr("Hapus kata sandi \(login.host)?", "Delete the password for \(login.host)?")
        alert.informativeText = login.username
        alert.addButton(withTitle: tr("Hapus", "Delete"))
        alert.addButton(withTitle: tr("Batal", "Cancel"))
        if alert.runModal() == .alertFirstButtonReturn {
            revealed[login.id] = nil
            store.delete(login)
        }
    }

    private func importCSV() {
        let panel = NSOpenPanel()
        panel.title = tr("Impor Kata Sandi (CSV)", "Import Passwords (CSV)")
        panel.message = tr("Pilih file CSV hasil ekspor Google Password Manager, Chrome, Edge, Firefox, atau app Passwords Mac.",
                           "Choose a CSV exported from Google Password Manager, Chrome, Edge, Firefox, or the Mac Passwords app.")
        panel.allowedContentTypes = [.commaSeparatedText, .plainText]
        guard panel.runModal() == .OK, let url = panel.url else { return }

        let alert = NSAlert()
        if let result = store.importCSV(from: url) {
            alert.messageText = tr("Impor selesai", "Import finished")
            alert.informativeText = tr(
                "\(result.added) baru, \(result.updated) diperbarui, \(result.skipped) dilewati.\n\nFile CSV berisi kata sandi tanpa enkripsi. Hapus file itu sekarang (dan kosongkan Tong Sampah).",
                "\(result.added) new, \(result.updated) updated, \(result.skipped) skipped.\n\nThe CSV file holds passwords without encryption. Delete it now (and empty the Trash).")
            alert.addButton(withTitle: tr("Pindahkan CSV ke Tong Sampah", "Move CSV to Trash"))
            alert.addButton(withTitle: tr("Biarkan", "Keep"))
            if alert.runModal() == .alertFirstButtonReturn {
                try? FileManager.default.trashItem(at: url, resultingItemURL: nil)
            }
        } else {
            alert.messageText = tr("File tidak dikenali", "File not recognized")
            alert.informativeText = tr("CSV harus punya kolom url dan password (format Google, Chrome, Edge, Firefox, atau Passwords).",
                                       "The CSV needs url and password columns (Google, Chrome, Edge, Firefox, or Passwords format).")
            alert.runModal()
        }
    }

    private func exportCSV() async {
        let warning = NSAlert()
        warning.messageText = tr("Ekspor kata sandi?", "Export passwords?")
        warning.informativeText = tr("File CSV akan berisi semua kata sandi tanpa enkripsi. Siapa pun yang membuka file itu bisa membacanya. Impor ke tujuan, lalu segera hapus filenya.",
                                     "The CSV will contain every password without encryption. Anyone who opens it can read them. Import it where you need it, then delete it right away.")
        warning.addButton(withTitle: tr("Lanjutkan", "Continue"))
        warning.addButton(withTitle: tr("Batal", "Cancel"))
        guard warning.runModal() == .alertFirstButtonReturn,
              await store.unlock(reason: tr("mengekspor kata sandi", "export passwords"), force: true) else { return }

        let panel = NSSavePanel()
        panel.nameFieldStringValue = "PY-Surf-kata-sandi.csv"
        panel.allowedContentTypes = [.commaSeparatedText]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try store.exportCSV().write(to: url, atomically: true, encoding: .utf8)
        } catch {
            NSAlert(error: error).runModal()
        }
    }
}
