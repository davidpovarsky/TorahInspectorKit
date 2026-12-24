import Foundation
import SwiftUI
import TorahInspectorCore

public extension TorahInspectorSearchCapability {
    /// `ownerID` is the host's existing presentation/source/configuration
    /// lifetime. Keep it stable across body evaluation; change it on replacement.
    /// It is only UI identity and never a document ID or permission grant.
    init(registry: TorahProviderRegistry, ownerID: String, allowNetwork: Bool = false,
         corpus: TorahInspectorCorpusCapability? = nil, theme: TorahInspectorTheme = .native,
         validate: @escaping @MainActor @Sendable () throws -> Void) {
        self.init { navigation in
            TorahInspectorUnifiedSearchView(registry: registry, allowNetwork: allowNetwork,
                corpus: corpus, theme: theme, navigation: navigation, validate: validate)
                .id(TorahInspectorSearchOwner(registry: ObjectIdentifier(registry),
                    ownerID: Data(ownerID.utf8), allowNetwork: allowNetwork))
        }
    }
}

private struct TorahInspectorSearchOwner: Hashable {
    let registry: ObjectIdentifier
    let ownerID: Data
    let allowNetwork: Bool
}

/// Uses the original Inspector navigation destination and its full-source
/// reader. Search snippets remain previews, never inserted or quoted as text.
@MainActor
private struct TorahInspectorUnifiedSearchView: View {
    @State private var model: TorahInspectorSearchModel
    @State private var navigationError: String?
    @State private var isVisible = false
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var phase
    let theme: TorahInspectorTheme
    let navigation: TorahInspectorSearchNavigation

    init(registry: TorahProviderRegistry, allowNetwork: Bool,
         corpus: TorahInspectorCorpusCapability?, theme: TorahInspectorTheme,
         navigation: TorahInspectorSearchNavigation,
         validate: @escaping @MainActor @Sendable () throws -> Void) {
        _model = State(initialValue: TorahInspectorSearchModel(registry: registry,
            allowNetwork: allowNetwork, corpus: corpus, validate: validate))
        self.theme = theme
        self.navigation = navigation
    }

    var body: some View {
        VStack(spacing: 12) {
            searchField
                .submitLabel(.search)
                .onSubmit { model.reload() }
            Picker(TorahStrings.text("Source provider", locale: locale),
                selection: Binding(get: { model.scope }, set: { model.setScope($0); navigationError = nil })) {
                Text(TorahStrings.text("All sources", locale: locale)).tag(TorahInspectorSearchScope.all)
                ForEach(model.descriptors) { provider in
                    Text(provider.displayName).tag(TorahInspectorSearchScope.provider(provider.id))
                }
                if case .provider(let id) = model.scope,
                   !model.descriptors.contains(where: { $0.id == id }) {
                    Text(id).tag(TorahInspectorSearchScope.provider(id))
                }
            }
            .pickerStyle(.menu)
            .accessibilityIdentifier("torah-unified-search-provider")
            if !model.allowNetwork {
                theme.text(TorahStrings.text("Only local sources are searched.", locale: locale),
                    style: .caption, tone: .secondary)
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: theme.rowSpacing(12)) {
                    if model.corpus != nil { corpusStatus }
                    if let navigationError { warning(navigationError) }
                    if let error = model.error { warning(TorahStrings.message(for: error, locale: locale)) }
                    // Not by offset: the hits below are, and a lazy stack that is given one ID twice leaves a row out. The first
                    // local hit was missing whenever Sefaria was off.
                    ForEach(model.failures, id: \.providerID) { failure in
                        VStack(alignment: .leading, spacing: 4) {
                            theme.text(providerName(failure.providerID), style: .rowTitle)
                            warning(TorahStrings.message(for: failure.error, locale: locale))
                        }
                        .padding(.vertical, theme.looseRowPadding(12))
                    }
                    ForEach(Array(model.hits.enumerated()), id: \.offset) { _, hit in
                        Button {
                            do { navigation.navigateToFullSource(try model.selection(for: hit)) }
                            catch { navigationError = TorahStrings.message(for: error, locale: locale) }
                        } label: {
                            theme.container(.searchResult, padding: 12, cornerRadius: 10) {
                                VStack(alignment: .leading, spacing: 6) {
                                    theme.text(hit.title, style: .heading)
                                    if let reference = TorahInspectorPresentation.reference(hit: hit) {
                                        theme.text(reference, style: .caption, tone: .secondary)
                                    }
                                    theme.text(hit.snippet, style: .body).lineLimit(3)
                                    HStack {
                                        theme.text(providerName(hit.searchProviderID), style: .caption, tone: .secondary)
                                        if let edition = hit.editionDisplayName {
                                            theme.text(edition, style: .caption, tone: .secondary)
                                        }
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .combine)
                        .accessibilityHint(TorahStrings.text("Open the exact source edition", locale: locale))
                        .accessibilityIdentifier("torah-unified-search-result-\(hit.source.identityKey)")
                    }
                    if model.isLoading { ProgressView().frame(maxWidth: .infinity) }
                    else if model.hasSearched, model.hits.isEmpty, model.failures.isEmpty {
                        theme.text(TorahStrings.text(model.descriptors.contains(where: { $0.capabilities.contains(.search) })
                            ? "No results" : "Search is unavailable.", locale: locale), style: .body, tone: .secondary)
                            .padding(.vertical, theme.looseRowPadding(12))
                    }
                    if !model.nextCursors.isEmpty {
                        theme.textButton(TorahStrings.text("More results", locale: locale)) { model.loadMore() }
                            .padding(.vertical, theme.looseRowPadding(12))
                            .disabled(model.isLoading)
                            .accessibilityIdentifier("torah-unified-search-more")
                    }
                    if model.error != nil || !model.failures.isEmpty {
                        theme.textButton(TorahStrings.text("Retry search", locale: locale)) { model.reload() }
                            .padding(.vertical, theme.looseRowPadding(12))
                            .disabled(model.isLoading)
                    }
                }
            }
        }
        .padding()
        .foregroundStyle(theme.primaryText)
        .tint(theme.accent)
        .background(theme.background)
        .onAppear {
            isVisible = true
            if phase == .active { model.activate() }
        }
        .onChange(of: phase) { _, phase in
            if isVisible, phase == .active { model.activate() } else { model.retire() }
        }
        .onDisappear { isVisible = false; model.retire() }
    }

    @ViewBuilder
    private var searchField: some View {
        let placeholder = TorahStrings.text("Search Torah sources", locale: locale)
        let query = Binding(get: { model.query }, set: { model.setQuery($0); navigationError = nil })
        let identifier = "torah-unified-search-query"
        if let field = theme.components.searchField {
            field(TorahInspectorSearchFieldContext(
                text: query, placeholder: placeholder, accessibilityIdentifier: identifier
            ))
        } else {
            TextField(placeholder, text: query)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier(identifier)
        }
    }

    private var corpusStatus: some View {
        theme.container(.notice, padding: 12, cornerRadius: 10) {
            VStack(alignment: .leading, spacing: 6) {
                theme.text(TorahStrings.text("Local library", locale: locale), style: .heading)
                if let status = model.corpusStatus {
                    theme.label(TorahStrings.corpusStatus(status, locale: locale),
                        icon: status == .ready ? .libraryReady : .library, style: .body, tone: .primary)
                } else if let error = model.corpusError {
                    warning(TorahStrings.message(for: error, locale: locale))
                } else { ProgressView() }
                if model.canOpenLibrary {
                    theme.textButton(TorahStrings.text("Open library settings", locale: locale)) {
                        do { try model.openLibrary() }
                        catch { navigationError = TorahStrings.message(for: error, locale: locale) }
                    }
                    .accessibilityIdentifier("torah-shared-library-settings")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .contain)
    }

    private func warning(_ message: String) -> some View {
        theme.label(message, icon: .warning, style: .notice, tone: .secondary)
    }

    private func providerName(_ id: String) -> String {
        model.descriptors.first(where: { $0.id == id })?.displayName ?? id
    }
}
