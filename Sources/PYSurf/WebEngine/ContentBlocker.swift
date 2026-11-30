//
//  ContentBlocker.swift
//  PY-Surf
//
//  Pemblokir pelacak & iklan bawaan berbasis WKContentRuleList.
//  WebKit mengompilasi aturan ini menjadi bytecode, jadi pemblokiran
//  sangat cepat dan tidak membebani halaman.
//
//  Daftar ini sengaja kecil (domain pelacak dan iklan paling umum, hanya untuk
//  permintaan pihak ketiga). Fase berikutnya: impor daftar besar seperti EasyList.
//

import Foundation
import Observation
import WebKit

extension Notification.Name {
    static let contentBlockerChanged = Notification.Name("PYSurfContentBlockerChanged")
}

@MainActor
@Observable
final class ContentBlocker {
    private static let enabledKey = "contentBlockerEnabled"
    private static let identifier = "PYSurfTrackers-v1"

    var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: Self.enabledKey)
            NotificationCenter.default.post(name: .contentBlockerChanged, object: nil)
        }
    }

    @ObservationIgnored private(set) var ruleList: WKContentRuleList?

    init() {
        isEnabled = UserDefaults.standard.object(forKey: Self.enabledKey) as? Bool ?? true
        Task { await compile() }
    }

    private func compile() async {
        guard let store = WKContentRuleListStore.default() else { return }
        if let list = try? await store.compileContentRuleList(
            forIdentifier: Self.identifier,
            encodedContentRuleList: Self.rulesJSON
        ) {
            ruleList = list
            NotificationCenter.default.post(name: .contentBlockerChanged, object: nil)
        }
    }

    // MARK: - Aturan

    /// Domain pelacak & iklan pihak ketiga yang diblokir.
    static let blockedDomains = [
        // Iklan
        "doubleclick.net", "googlesyndication.com", "googleadservices.com", "adservice.google.com",
        "amazon-adsystem.com", "adnxs.com", "criteo.com", "criteo.net", "taboola.com", "outbrain.com",
        "pubmatic.com", "rubiconproject.com", "openx.net", "casalemedia.com", "advertising.com",
        "adform.net", "smartadserver.com", "yieldmo.com", "media.net", "zedo.com",
        // Analitik & pelacak
        "google-analytics.com", "googletagmanager.com", "googletagservices.com",
        "scorecardresearch.com", "quantserve.com", "hotjar.com", "mixpanel.com",
        "segment.io", "segment.com", "chartbeat.com", "newrelic.com", "nr-data.net",
        "connect.facebook.net", "analytics.twitter.com", "ads-twitter.com", "bat.bing.com",
        "clarity.ms", "mouseflow.com", "crazyegg.com", "fullstory.com",
        "branch.io", "appsflyer.com", "adjust.com", "moatads.com", "krxd.net",
    ]

    static var rulesJSON: String {
        let rules: [[String: Any]] = blockedDomains.map { domain in
            [
                "trigger": [
                    "url-filter": "^[^:]+://+([^:/]+\\.)?" + NSRegularExpression.escapedPattern(for: domain) + "[:/]",
                    "load-type": ["third-party"],
                ],
                "action": ["type": "block"],
            ]
        }
        guard let data = try? JSONSerialization.data(withJSONObject: rules),
              let json = String(data: data, encoding: .utf8) else { return "[]" }
        return json
    }
}
