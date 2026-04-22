import Foundation

struct QuizEngine {

    func generateSession(from songs: [Song], count: Int = 10) -> QuizSession {
        let pool = songs.filter { $0.previewURL != nil }
        guard !pool.isEmpty else { return QuizSession(questions: [], startedAt: Date()) }

        let allYears = Array(Set(pool.compactMap { $0.fifaYears.first }))
        let selected = Array(pool.shuffled().prefix(count))

        let questions: [QuizQuestion] = selected.compactMap { song in
            guard let correctYear = song.fifaYears.first else { return nil }
            let distractors = distractorYears(for: correctYear, in: allYears)
            let options = ([correctYear] + distractors).shuffled()
            return QuizQuestion(song: song, yearOptions: options, correctYear: correctYear)
        }

        return QuizSession(questions: questions, startedAt: Date())
    }

    /// Generates a session preserving the server-defined order of `songs`.
    /// `pool` provides the full catalogue for distractor selection.
    func generateSession(for songs: [Song], from pool: [Song]) -> QuizSession {
        let allYears = Array(Set(pool.compactMap { $0.fifaYears.first }))

        let questions: [QuizQuestion] = songs.compactMap { song in
            guard song.previewURL != nil,
                  let correctYear = song.fifaYears.first else { return nil }
            let distractors = distractorYears(for: correctYear, in: allYears)
            guard distractors.count == 3 else { return nil }
            let options = ([correctYear] + distractors).shuffled()
            return QuizQuestion(song: song, yearOptions: options, correctYear: correctYear)
        }

        return QuizSession(questions: questions, startedAt: Date())
    }

    func distractorYears(for correctYear: Int, in pool: [Int]) -> [Int] {
        let candidates = pool
            .filter { $0 != correctYear }
            .sorted { abs($0 - correctYear) < abs($1 - correctYear) }
        return Array(candidates.prefix(3))
    }
}
