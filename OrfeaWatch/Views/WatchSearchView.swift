import SwiftUI
import PlexKit

/// Search the library: type with Scribble, the keyboard or dictation.
struct WatchSearchView: View {
    @Environment(WatchModel.self) private var model

    var body: some View {
        if let server = model.server {
            WatchSearchPage(serverID: server.id)
                .id(server.id)
        }
    }
}

private struct WatchSearchPage: View {
    @Environment(WatchModel.self) private var model
    @Environment(PlayerController.self) private var player

    @State private var query = ""
    @State private var search = LibrarySearch()
    @State private var recents: RecentSearches

    init(serverID: String) {
        _recents = State(initialValue: RecentSearches(serverID: serverID))
    }

    var body: some View {
        List {
            // A row of its own: `searchable` leaves an empty page without a field.
            TextField("Artists, Albums, Songs", text: $query)
                .submitLabel(.search)
                .onSubmit { recents.add(query) }

            if query.isEmpty {
                recentSearches
            } else {
                ForEach(search.results) { results in
                    Section(results.kind.title) {
                        ForEach(results.items.prefix(6)) { item in
                            row(item)
                        }
                    }
                }
                status
            }
        }
        .navigationTitle("Search")
        .task(id: search.request(query)) {
            guard let server = model.server else { return }
            await search.run(search.request(query), server: server, recents: recents)
        }
    }

    @ViewBuilder
    private var recentSearches: some View {
        if !recents.items.isEmpty {
            Section("Recent Searches") {
                ForEach(recents.items, id: \.self) { text in
                    Button { query = text } label: {
                        Label(text, systemImage: "clock.arrow.circlepath").lineLimit(2)
                    }
                }
                .onDelete { offsets in
                    for text in offsets.map({ recents.items[$0] }) { recents.remove(text) }
                }
            }
            Button("Clear Recent Searches", role: .destructive) { recents.clear() }
        }
    }

    /// Rows, not a page over the list: the field stays in reach.
    @ViewBuilder
    private var status: some View {
        if search.hasFailed {
            VStack(spacing: 4) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                Text("Couldn't Search")
                    .font(.headline)
                Text("Your server didn't answer. Check your connection and try again.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            Button("Retry") { search.retry() }
        } else if search.results.isEmpty {
            SearchStatus(search: search, query: query)
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
        }
    }

    @ViewBuilder
    private func row(_ item: PlexMetadata) -> some View {
        switch item.kind {
        case .artist:
            NavigationLink {
                WatchArtistView(artist: item)
            } label: {
                HStack(spacing: 10) {
                    WatchArtwork(path: item.thumb, size: 36, isCircle: true)
                    Text(item.title).lineLimit(2)
                }
            }
        case .album:
            NavigationLink { WatchTrackListView(album: item) } label: { WatchItemRow(item: item) }
        case .playlist:
            NavigationLink { WatchTrackListView(playlist: item) } label: { WatchItemRow(item: item) }
        default:
            Button {
                player.play([item])
            } label: {
                WatchItemRow(item: item)
            }
        }
    }
}
