import SwiftUI

struct HomeView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var currentSong: Song?

    var body: some View {
        ZStack {
            Color(red: 0.039, green: 0.039, blue: 0.039)
                .ignoresSafeArea()

            VStack(spacing: 24) {
                Text("Pitch Tunes")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)

                if let song = currentSong {
                    VStack(spacing: 6) {
                        Text(song.title)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                        Text(song.artist)
                            .font(.system(size: 15))
                            .foregroundStyle(Color(white: 0.56))
                    }
                    .padding(.horizontal, 16)
                    .multilineTextAlignment(.center)
                }

                Text(playbackLabel)
                    .font(.system(size: 13))
                    .foregroundStyle(Color(white: 0.56))

                Button {
                    playRandom()
                } label: {
                    Text("Play Random Song")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color(red: 0, green: 0.784, blue: 0.325))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 16)
            }
        }
    }

    private var playbackLabel: String {
        switch env.audioService.playbackState {
        case .idle:      return "Idle"
        case .loading:   return "Loading…"
        case .playing:   return "Playing"
        case .paused:    return "Paused"
        case .completed: return "Completed"
        case .error(let e): return "Error: \(e)"
        }
    }

    private func playRandom() {
        guard
            let song = env.songRepository.randomSong(),
            let urlString = song.previewURL,
            let url = URL(string: urlString)
        else {
            print("[HomeView] No playable song found — run scripts/enrich_songs.py first")
            return
        }
        currentSong = song
        print("Answer: \(song.title) — FIFA \(song.fifaYears.first.map(String.init) ?? "?")")
        Task {
            await env.audioService.play(url: url)
        }
    }
}
