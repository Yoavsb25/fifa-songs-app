import SwiftUI

struct QuizView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var viewModel: QuizViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var shareImage: UIImage? = nil
    @State private var showShareSheet = false

    init(mode: QuizMode = .random) {
        _viewModel = State(initialValue: QuizViewModel(mode: mode))
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            if viewModel.showingEndOfRound {
                EndOfRoundView(
                    sessionStore: viewModel.sessionStore,
                    mode: viewModel.mode,
                    onShare: handleShare,
                    onPlayAgain: {
                        viewModel.restartSession(songRepository: env.songRepository)
                    },
                    onHome: { dismiss() }
                )
                .transition(.opacity)
            } else {
                quizContent
            }
        }
        .animation(.easeInOut(duration: 0.3), value: viewModel.showingEndOfRound)
        .onAppear {
            viewModel.start(
                songRepository: env.songRepository,
                audioService: env.audioService,
                statsStore: env.statsStore
            )
        }
        .overlay(alignment: .bottom) {
            if viewModel.showingResult, let lastAnswer = viewModel.sessionStore.answers.last {
                ResultView(
                    answer: lastAnswer,
                    onNext: { viewModel.advanceToNext() }
                )
                .ignoresSafeArea()
            }
        }
        .animation(.spring(duration: 0.35), value: viewModel.showingResult)
        .sheet(isPresented: $showShareSheet) {
            if let image = shareImage {
                ShareSheet(items: [image])
            }
        }
    }

    private func handleShare() {
        shareImage = viewModel.makeShareCard()
        if shareImage != nil {
            showShareSheet = true
        }
    }

    private var quizContent: some View {
        VStack(spacing: 0) {
            // Score / streak strip
            HStack {
                Text("\(viewModel.sessionStore.score)")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                    .animation(.spring(), value: viewModel.sessionStore.score)

                Spacer()

                Text("Q\(min(viewModel.sessionStore.currentIndex + 1, 10)) / 10")
                    .font(.system(size: 13))
                    .foregroundStyle(AppColors.textSecondary)

                Spacer()

                if viewModel.sessionStore.streak > 0 {
                    Label("\(viewModel.sessionStore.streak)", systemImage: "flame.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(AppColors.amber)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 8)

            // Audio player
            AudioPlayerControlView(
                audioService: env.audioService,
                onPlayPause: { viewModel.togglePlayPause() }
            )
            .padding(.horizontal, 16)
            .padding(.vertical, 16)

            Spacer()

            // Answer tiles grid
            if let question = viewModel.sessionStore.currentQuestion {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(Array(question.yearOptions.enumerated()), id: \.element) { index, year in
                        AnswerTileView(
                            year: year,
                            correctYear: question.correctYear,
                            selectedYear: viewModel.selectedYear,
                            isAnswerRevealed: viewModel.isAnswerRevealed,
                            index: index,
                            onTap: { viewModel.tapAnswer(year) }
                        )
                    }
                }
                .padding(.horizontal, 16)
            }

            // Skip button
            Button(action: { viewModel.skip() }) {
                Text("Skip")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(AppColors.border, lineWidth: 1.5)
                    )
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 32)
        }
    }
}
