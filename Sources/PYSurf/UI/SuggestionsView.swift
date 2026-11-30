//
//  SuggestionsView.swift
//  PY-Surf
//
//  Daftar saran di bawah address bar.
//

import SwiftUI

struct SuggestionsView: View {
    var manager: TabManager

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(manager.suggestions.enumerated()), id: \.element.id) { index, suggestion in
                Button {
                    manager.choose(suggestion)
                } label: {
                    SuggestionRow(suggestion: suggestion, isSelected: manager.selectedSuggestionIndex == index)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .frame(width: 620)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.regularMaterial)
                .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
        )
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.separator))
    }
}

private struct SuggestionRow: View {
    let suggestion: Suggestion
    let isSelected: Bool

    private var icon: String {
        switch suggestion.kind {
        case .search: return "magnifyingglass"
        case .openTab: return "square.on.square"
        case .bookmark: return "star"
        case .history: return "clock"
        }
    }

    private var badge: String? {
        switch suggestion.kind {
        case .openTab: return tr("Pindah ke tab", "Switch to tab")
        case .search: return tr("Cari", "Search")
        case .bookmark, .history: return nil
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .frame(width: 18)
                .foregroundStyle(isSelected ? Color.white : Color.secondary)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 1) {
                Text(suggestion.title)
                    .lineLimit(1)
                    .truncationMode(.tail)
                if suggestion.kind != .search {
                    Text(suggestion.subtitle)
                        .font(.caption)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .foregroundStyle(isSelected ? Color.white.opacity(0.85) : Color.secondary)
                }
            }

            Spacer(minLength: 8)

            if let badge {
                Text(badge)
                    .font(.caption)
                    .foregroundStyle(isSelected ? Color.white.opacity(0.85) : Color.secondary)
            }
        }
        .foregroundStyle(isSelected ? Color.white : Color.primary)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 7)
                .fill(isSelected ? Color.accentColor : Color.clear)
        )
        .contentShape(Rectangle())
    }
}
