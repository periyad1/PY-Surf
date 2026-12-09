//
//  PasswordBridge.swift
//  PY-Surf
//
//  Penghubung halaman web ↔ kata sandi tersimpan (1.2).
//  Skrip berjalan di "dunia" JavaScript terpisah (WKContentWorld khusus PY-Surf),
//  jadi situs tidak bisa membaca skrip, pesan, atau kata sandi dari PY-Surf.
//  Skrip hanya: (1) memberi tahu ada form login, (2) mengirim nama pengguna +
//  kata sandi saat form dikirim, agar PY-Surf bisa menawarkan menyimpannya.
//  Mengisi form hanya terjadi bila pengguna memilih akun (dengan Touch ID).
//

import Foundation
import WebKit

struct PasswordOffer: Equatable {
    let tabID: UUID
    let host: String
    let username: String
    let password: String
    /// True: akun ini sudah tersimpan dengan kata sandi lain.
    let isUpdate: Bool
}

@MainActor
enum PasswordBridge {
    static let world = WKContentWorld.world(name: "PYSurfPasswords")
    static let handlerName = "pysurfPassword"

    /// Pasang skrip & penerima pesan pada konfigurasi web (sekali per jendela/workspace).
    static func install(on configuration: WKWebViewConfiguration, manager: TabManager) {
        let controller = configuration.userContentController
        controller.addUserScript(WKUserScript(source: script, injectionTime: .atDocumentEnd,
                                              forMainFrameOnly: false, in: world))
        controller.add(Handler(manager: manager), contentWorld: world, name: handlerName)
    }

    /// Penerima pesan; memegang TabManager secara lemah agar tidak terjadi siklus memori.
    private final class Handler: NSObject, WKScriptMessageHandler {
        weak var manager: TabManager?
        init(manager: TabManager) { self.manager = manager }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            MainActor.assumeIsolated {
                manager?.handlePasswordMessage(message)
            }
        }
    }

    /// Isi form di frame tempat form login ditemukan.
    static func fill(_ webView: WKWebView, frame: WKFrameInfo?, username: String, password: String) async -> Bool {
        let result = try? await webView.callAsyncJavaScript(fillScript, arguments: ["u": username, "p": password],
                                                           in: frame, contentWorld: world)
        return (result as? Bool) ?? false
    }

    // MARK: - JavaScript

    private static let script = #"""
    (() => {
      if (window.__pysurfPW) return;
      window.__pysurfPW = true;
      const post = (m) => { try { webkit.messageHandlers.pysurfPassword.postMessage(m); } catch (e) {} };
      const visible = (el) => !!(el && (el.offsetWidth || el.offsetHeight || el.getClientRects().length));
      const textTypes = ['', 'text', 'email', 'tel'];
      const passwords = () => Array.from(document.querySelectorAll('input[type=password]')).filter(visible);
      const userLike = (i) => /user|email|e-mail|login|akun|nim|nip|nik|name|identifier|account/i
        .test([i.name, i.id, i.getAttribute('autocomplete') || '', i.getAttribute('placeholder') || '', i.getAttribute('aria-label') || ''].join(' '));
      const textInputs = (scope) => Array.from((scope || document).querySelectorAll('input'))
        .filter(i => visible(i) && textTypes.includes((i.getAttribute('type') || '').toLowerCase()));
      const userFieldFor = (pw) => {
        const inputs = textInputs(pw.form || document);
        let before = null;
        for (const i of inputs) {
          if (i.compareDocumentPosition(pw) & Node.DOCUMENT_POSITION_FOLLOWING) before = i;
        }
        return before || inputs.find(userLike) || null;
      };
      const standaloneUser = () => {
        const inputs = textInputs(document);
        return inputs.find(i => (i.getAttribute('autocomplete') || '').includes('username'))
          || inputs.find(i => (i.getAttribute('type') || '').toLowerCase() === 'email')
          || null;
      };

      let lastSent = '';
      const capture = () => {
        const pws = passwords().filter(p => p.value);
        if (pws.length) {
          const pw = pws.find(p => (p.getAttribute('autocomplete') || '').includes('new-password')) || pws[0];
          const user = userFieldFor(pw);
          const key = (user ? user.value : '') + '\u0000' + pw.value;
          if (key === lastSent) return;
          lastSent = key;
          post({ type: 'submit', username: user ? user.value.trim() : '', password: pw.value });
        } else {
          const user = standaloneUser();
          if (user && user.value.trim()) post({ type: 'username', username: user.value.trim() });
        }
      };
      document.addEventListener('submit', capture, true);
      document.addEventListener('click', (e) => {
        const t = e.target && e.target.closest && e.target.closest('button, input[type=submit], input[type=button], [role=button], a');
        if (t) capture();
      }, true);
      document.addEventListener('keydown', (e) => {
        if (e.key === 'Enter' && e.target && e.target.tagName === 'INPUT') capture();
      }, true);

      // Isi otomatis saat kotak login diklik: hanya klik mouse/trackpad sungguhan (isTrusted) pada kotak yang benar-benar terlihat.
      // Fokus otomatis dari situs (autofocus, el.focus()) sengaja tidak dipakai.
      const reallyVisible = (el) => {
        if (!visible(el)) return false;
        const r = el.getBoundingClientRect();
        if (r.width < 8 || r.height < 8) return false;
        for (let n = el; n && n.nodeType === 1; n = n.parentElement) {
          const s = getComputedStyle(n);
          if (s.visibility === 'hidden' || s.display === 'none' || parseFloat(s.opacity) < 0.1) return false;
        }
        return true;
      };
      const isLoginField = (el) => {
        if (!el || el.tagName !== 'INPUT') return false;
        const type = (el.getAttribute('type') || '').toLowerCase();
        if (type === 'password') return true;
        if (!textTypes.includes(type)) return false;
        const pws = passwords();
        if (pws.length) return pws.some(pw => userFieldFor(pw) === el);
        return el === standaloneUser();
      };
      const onFieldActivate = (e) => {
        if (!e.isTrusted) return;
        const el = e.target;
        if (isLoginField(el) && reallyVisible(el)) post({ type: 'fieldFocus' });
      };
      document.addEventListener('mousedown', onFieldActivate, true);

      let lastState = '';
      const scan = () => {
        const hasPassword = passwords().length > 0;
        const hasUser = hasPassword || !!standaloneUser();
        const state = hasPassword + '|' + hasUser;
        if (state === lastState) return;
        lastState = state;
        if (hasUser) post({ type: 'form', hasPassword });
      };
      scan();
      let timer = null;
      new MutationObserver(() => {
        if (timer) return;
        timer = setTimeout(() => { timer = null; scan(); }, 700);
      }).observe(document.documentElement, { childList: true, subtree: true });
    })();
    """#

    private static let fillScript = #"""
    const visible = (el) => !!(el && (el.offsetWidth || el.offsetHeight || el.getClientRects().length));
    const setValue = (el, value) => {
      el.focus();
      Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set.call(el, value);
      el.dispatchEvent(new Event('input', { bubbles: true }));
      el.dispatchEvent(new Event('change', { bubbles: true }));
    };
    const textTypes = ['', 'text', 'email', 'tel'];
    const pws = Array.from(document.querySelectorAll('input[type=password]')).filter(visible);
    const pw = pws.find(p => !(p.getAttribute('autocomplete') || '').includes('new-password')) || pws[0];
    const inputs = Array.from((pw && pw.form || document).querySelectorAll('input'))
      .filter(i => visible(i) && textTypes.includes((i.getAttribute('type') || '').toLowerCase()));
    let user = null;
    if (pw) {
      for (const i of inputs) { if (i.compareDocumentPosition(pw) & Node.DOCUMENT_POSITION_FOLLOWING) user = i; }
    }
    if (!user) {
      user = inputs.find(i => (i.getAttribute('autocomplete') || '').includes('username'))
        || inputs.find(i => (i.getAttribute('type') || '').toLowerCase() === 'email')
        || (pw ? null : inputs[0]) || null;
    }
    let filled = false;
    if (user && u && !user.readOnly && !user.disabled) { setValue(user, u); filled = true; }
    if (pw && p) { setValue(pw, p); filled = true; }
    return filled;
    """#
}

// MARK: - TabManager

extension TabManager {
    func handlePasswordMessage(_ message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let type = body["type"] as? String,
              let tab = tabs.first(where: { $0.webView === message.webView }) else { return }
        let origin = message.frameInfo.securityOrigin
        let host = origin.host.lowercased()
        // Hanya halaman HTTPS (atau localhost untuk pengujian).
        guard !host.isEmpty, origin.`protocol` == "https" || host == "localhost" else { return }
        let store = services.passwords

        switch type {
        case "form":
            tab.noteLoginForm(host: host, frame: message.frameInfo)
            if store.fillMode == .onLoad, (body["hasPassword"] as? Bool) == true {
                autoFill(tab: tab, host: host, frame: message.frameInfo, chooseIfMany: false)
            }

        case "fieldFocus":
            tab.noteLoginForm(host: host, frame: message.frameInfo)
            if store.fillMode != .button {
                autoFill(tab: tab, host: host, frame: message.frameInfo, chooseIfMany: true)
            }

        case "username":
            if let username = body["username"] as? String, !username.isEmpty {
                tab.pendingUsername = (PasswordStore.baseDomain(host), username, Date())
            }

        case "submit":
            guard !isPrivate, store.offerToSave, !store.isNeverSave(host),
                  let password = body["password"] as? String, !password.isEmpty else { return }
            var username = (body["username"] as? String) ?? ""
            // Login dua langkah (mis. Google): nama pengguna dari halaman sebelumnya.
            if username.isEmpty, let pending = tab.pendingUsername,
               pending.domain == PasswordStore.baseDomain(host), Date().timeIntervalSince(pending.date) < 600 {
                username = pending.value
            }
            if let existing = store.login(host: host, username: username) {
                guard store.storedPassword(for: existing) != password else { return }
                passwordOffer = PasswordOffer(tabID: tab.id, host: host, username: username, password: password, isUpdate: true)
            } else {
                passwordOffer = PasswordOffer(tabID: tab.id, host: host, username: username, password: password, isUpdate: false)
            }

        default:
            break
        }
    }

    // MARK: Isi otomatis

    /// Isi otomatis sekali per halaman. Hanya tab yang sedang dilihat, dan frame yang
    /// satu domain dengan halaman utama (iframe dari situs lain, mis. iklan, diabaikan).
    private func autoFill(tab: BrowserTab, host: String, frame: WKFrameInfo, chooseIfMany: Bool) {
        guard tab.id == selectedID, !tab.autoFillAttempted, readerArticle == nil else { return }
        if !frame.isMainFrame {
            guard let pageHost = tab.webView.url?.host()?.lowercased(),
                  PasswordStore.baseDomain(pageHost) == PasswordStore.baseDomain(host) else { return }
        }
        let candidates = services.passwords.autoFillCandidates(for: host)
        guard !candidates.isEmpty else { return }
        if candidates.count == 1, let login = candidates.first {
            tab.autoFillAttempted = true
            fillLogin(login, in: tab, frame: frame)
        } else if chooseIfMany {
            tab.autoFillAttempted = true
            passwordMenuRequest += 1
        }
    }

    // MARK: Tawaran simpan

    func acceptPasswordOffer(username: String? = nil) {
        guard let offer = passwordOffer else { return }
        passwordOffer = nil
        if !services.passwords.save(host: offer.host, username: username ?? offer.username, password: offer.password) {
            NSSound.beep()
        }
    }

    func neverSavePasswords() {
        guard let offer = passwordOffer else { return }
        passwordOffer = nil
        services.passwords.addNeverSave(offer.host)
    }

    func dismissPasswordOffer() {
        passwordOffer = nil
    }

    // MARK: Isi

    /// Akun tersimpan yang cocok dengan form login di tab aktif.
    var loginsForSelectedTab: [SavedLogin] {
        guard let host = selectedTab?.loginFormHost else { return [] }
        return services.passwords.logins(for: host)
    }

    func fillLogin(_ login: SavedLogin) {
        guard let tab = selectedTab else { return }
        fillLogin(login, in: tab, frame: tab.loginFormFrame)
    }

    private func fillLogin(_ login: SavedLogin, in tab: BrowserTab, frame: WKFrameInfo?) {
        guard let host = tab.loginFormHost else { return }
        let store = services.passwords
        Task {
            let reason = tr("mengisi kata sandi untuk \(login.host)", "fill in the password for \(login.host)")
            guard let password = await store.password(for: login, reason: reason) else { return }
            // Tab atau halaman bisa berubah selama Touch ID; pastikan form-nya masih sama.
            guard tab.loginFormHost == host else { return }
            if !(await PasswordBridge.fill(tab.webView, frame: frame, username: login.username, password: password)) {
                NSSound.beep()
            }
        }
    }

    /// Menu "Isi Kata Sandi" (⌥⌘A): satu akun langsung diisi; lebih dari satu → pilih di tombol 🔑.
    func fillLoginFromMenu() {
        let logins = loginsForSelectedTab
        if logins.count == 1, let login = logins.first {
            fillLogin(login)
        } else if logins.isEmpty {
            NSSound.beep()
        } else {
            passwordMenuRequest += 1
        }
    }
}
