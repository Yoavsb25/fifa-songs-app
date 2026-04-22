import SwiftUI

struct HomeView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var viewModel = HomeViewModel()

    var body: some View {
        @Bindable var vm = viewModel

        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: 40) {
                Spacer()

                Text("Pitch Tunes")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(.white)

                Text("Hear the song. Guess the FIFA year.")
                    .font(.system(size: 15))
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)

                Spacer()

                Button {
                    viewModel.playTapped(songRepository: env.songRepository)
                } label: {
                    Text("Play")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppColors.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 48)
            }
        }
        .fullScreenCover(isPresented: $vm.showQuiz) {
            QuizView()
                .environment(env)
        }
        .alert("No songs available", isPresented: $vm.showEmptyPoolAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Run scripts/enrich_songs.py to populate preview URLs.")
        }
    }
}
