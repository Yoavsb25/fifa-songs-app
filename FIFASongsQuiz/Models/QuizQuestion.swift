import Foundation

struct QuizQuestion {
    let song: Song
    let yearOptions: [Int]  // exactly 4, shuffled (includes correctYear)
    let correctYear: Int    // == song.fifaYears[0]
}
