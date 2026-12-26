import SwiftUI

/// Finds songs and albums on Spotify. Return plays the first one.
struct SearchField: View {
    @Binding var query: String
    let account: SpotifyAccount
    let accent: Color
    let play: (String) -> Void
    @State private var results: [Library.Item] = []
    @State private var problem: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").font(.system(size: 12)).opacity(0.8)
                TextField("Search songs and albums", text: $query).textFieldStyle(.plain).font(.system(size: 13))
                    .onSubmit { if let first = results.first { choose(first) } }
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill").opacity(0.7)
                    }.buttonStyle(.plain).accessibilityLabel("Clear search")
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            .padding(.horizontal, 18)
            .padding(.bottom, 12)
            if !query.isEmpty {
                VStack(spacing: 0) {
                    if let problem {
                        Text(problem).font(.system(size: 12)).padding(14)
                    } else if results.isEmpty {
                        Text("No results").font(.system(size: 12)).opacity(0.8).padding(14)
                    }
                    ScrollView {
                        ForEach(results) { item in
                            Button {
                                choose(item)
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: item.uri.contains(":album:") ? "square.stack" : "music.note").font(
                                        .system(size: 11)
                                    ).foregroundStyle(accent).frame(width: 18)
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text(item.title).font(.system(size: 13, weight: item == results.first ? .bold : .regular))
                                        Text(item.artist).font(.system(size: 11)).opacity(0.8)
                                    }
                                    .lineLimit(1)
                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 18).frame(height: 36).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Play \(item.title) by \(item.artist)")
                        }
                    }
                    .frame(height: min(CGFloat(results.count) * 36, 252))
                }
                .frame(maxWidth: .infinity)
                .background(.black.opacity(0.18))
            }
        }
        // Cancelled and restarted on every keystroke, so only a pause searches.
        .task(id: query) {
            problem = nil
            let text = query.trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty else {
                results = []
                return
            }
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            do {
                let found = try await account.search(text)
                if !Task.isCancelled { results = found }
            } catch {
                if !Task.isCancelled {
                    results = []
                    problem = error.localizedDescription
                }
            }
        }
    }

    private func choose(_ item: Library.Item) {
        play(item.uri)
        query = ""
    }
}
