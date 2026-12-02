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
            TextField(TorahStrings.text("Search Torah sources", locale: locale),
                text: Binding(get: { model.query }, set: { model.setQuery($0); navigationError = nil }))
                .textFieldStyle(.roundedBorder)
                .submitLabel(.search)
                .onSubmit { model.reload() }
                .accessibilityIdentifier("torah-unified-search-query")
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
                Text(TorahStrings.text("Only local sources are searched.", locale: locale))
                    .font(.caption).foregroundStyle(theme.secondaryText)
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    if model.corpus != nil { corpusStatus }
                    if let navigationError { warning(navigationError) }
                    if let error = model.error { warning(TorahStrings.message(for: error, locale: locale)) }
                    ForEach(Array(model.failures.enumerated()), id: \.offset) { _, failure in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(providerName(failure.providerID)).font(.subheadline.weight(.semibold))
                            warning(TorahStrings.message(for: failure.error, locale: locale))
                        }
                    }
                    ForEach(Array(model.hits.enumerated()), id: \.offset) { _, hit in
                        Button {
                            do { navigation.navigateToFullSource(try model.selection(for: hit)) }
                            catch { navigationError = TorahStrings.message(for: error, locale: locale) }
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                theme.text(hit.title, role: .heading)
                                Text(hit.source.canonicalRef).font(.caption).foregroundStyle(theme.secondaryText)
                                theme.text(hit.snippet, role: .body).lineLimit(3)
                                HStack {
                                    Text(providerName(hit.searchProviderID))
                                    if let edition = hit.editionDisplayName { Text(edition) }
                                }.font(.caption).foregroundStyle(theme.secondaryText)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(theme.elevatedSurface, in: RoundedRectangle(cornerRadius: 10))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .combine)
                        .accessibilityHint(TorahStrings.text("Open the exact source edition", locale: locale))
                        .accessibilityIdentifier("torah-unified-search-result-\(hit.source.identityKey)")
                    }
                    if model.isLoading { ProgressView().frame(maxWidth: .infinity) }
                    else if model.hasSearched, model.hits.isEmpty, model.failures.isEmpty {
                        Text(TorahStrings.text(model.descriptors.contains(where: { $0.capabilities.contains(.search) })
                            ? "No results" : "Search is unavailable.", locale: locale))
                            .foregroundStyle(theme.secondaryText)
                    }
                    if !model.nextCursors.isEmpty {
                        Button(TorahStrings.text("More results", locale: locale)) { model.loadMore() }
                            .disabled(model.isLoading)
                            .accessibilityIdentifier("torah-unified-search-more")
                    }
                    if model.error != nil || !model.failures.isEmpty {
                        Button(TorahStrings.text("Retry search", locale: locale)) { model.reload() }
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

    private var corpusStatus: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(TorahStrings.text("Local library", locale: locale)).font(.headline)
            if let status = model.corpusStatus {
                Label(TorahStrings.corpusStatus(status, locale: locale), systemImage: status == .ready
                    ? "checkmark.circle" : "books.vertical")
            } else if let error = model.corpusError {
                warning(TorahStrings.message(for: error, locale: locale))
            } else { ProgressView() }
            if model.canOpenLibrary {
                Button(TorahStrings.text("Open library settings", locale: locale)) {
                    do { try model.openLibrary() }
                    catch { navigationError = TorahStrings.message(for: error, locale: locale) }
                }
                .accessibilityIdentifier("torah-shared-library-settings")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(theme.elevatedSurface, in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .contain)
    }

    private func warning(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.circle")
            .font(.callout).foregroundStyle(theme.secondaryText)
    }

    private func providerName(_ id: String) -> String {
        model.descriptors.first(where: { $0.id == id })?.displayName ?? id
    }
}
