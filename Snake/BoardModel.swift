//
//  BoardModel.swift
//  Snake
//
//  Created by Maciej Matyasik on 05/02/2025.
//

import Combine
import SwiftUI

enum Cell: Hashable, Identifiable {
    case empty(row: Int, col: Int)
    case snake(fragment: Int)
    case food

    var id: Self {
        self
    }
}

enum Direction: CaseIterable, Equatable {
    case left
    case right
    case up
    case down

    var diff: (row: Int, col: Int) {
        switch self {
        case .left: (row: 0, col: -1)
        case .right: (row: 0, col: 1)
        case .up: (row: -1, col: 0)
        case .down: (row: 1, col: 0)
        }
    }
}

@MainActor
final class BoardModel: ObservableObject {

    let rows: Int
    let cols: Int
    @Published var grid: [[Cell]]
    private(set) var snakePos: (row: Int, col: Int)
    private(set) var eatCount = 0

    private(set) var currentDirection: Direction = .up
    private var cancellable: AnyCancellable?
    let moveInterval: TimeInterval = 0.5

    @Published private(set) var paused = false

    init(rows: Int, cols: Int) {
        self.rows = rows
        self.cols = cols
        grid = Self.emptyGrid(rows: rows, cols: cols)
        let r = rows / 2
        let c = cols / 2
        snakePos = (r, c)
        grid[r][c] = .snake(fragment: 0)

        guard placeFood() else {
            fatalError("Cannot place food")
        }
    }

    var flatGrid: [Cell] {
        grid.flatMap { $0 }
    }

    private func tearDownTimer() {
        cancellable = nil
    }

    private func startTimer() {
        cancellable = Timer.publish(every: moveInterval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self, moveInterval] _ in
                assert(Thread.isMainThread)
                withAnimation(.linear(duration: moveInterval)) {
                    self?.move()
                }
            }
    }

    func pause() {
        paused = true
        tearDownTimer()
    }

    func resume() {
        paused = false
        startTimer()
    }

    private var emptyCellCount: Int {
        var emptyCount = 0

        for r in 0..<rows {
            for c in 0..<cols {
                if case .empty = grid[r][c] {
                    emptyCount += 1
                }
            }
        }
        return emptyCount
    }

    func placeFood() -> Bool {
        var emptyCount = emptyCellCount

        guard emptyCount > 0 else { return false }
        let foodAtCount = Int.random(in: 1...emptyCount)

        emptyCount = 0
        for r in 0..<rows {
            for c in 0..<cols {
                if case .empty = grid[r][c] {
                    emptyCount += 1
                    if emptyCount == foodAtCount {
                        grid[r][c] = .food
                        return true
                    }
                }
            }
        }
        return false
    }
}

extension BoardModel {
    static func emptyGrid(rows: Int, cols: Int) -> [[Cell]] {
        let cellRow = Array(repeating: Cell.empty(row: 0, col: 0), count: cols)
        var grid = Array(repeating: cellRow, count: rows)
        for r in 0..<rows {
            for c in 0..<cols {
                grid[r][c] = .empty(row: r, col: c)
            }
        }
        return grid
    }

    static func previewModel() -> BoardModel {
        let model = BoardModel(rows: 20, cols: 10)
        return model
    }
}

extension BoardModel {
    func changeDirectionTo(_ dir: Direction) {
        currentDirection = dir
    }

    func move() {
        guard !paused else { return }
        let diff = currentDirection.diff

        let (r, c) = snakePos
        let newSnakePos = (row: r + diff.row, col: c + diff.col)

        guard
            grid.indices.contains(newSnakePos.row)
                && grid[newSnakePos.row].indices.contains(newSnakePos.col)
        else {
            return
        }

        let snake = grid[r][c]
        grid[r][c] = .empty(row: r, col: c)

        let newPosContent = grid[newSnakePos.row][newSnakePos.col]
        grid[newSnakePos.row][newSnakePos.col] = snake
        if case .food = newPosContent {
            eatCount += 1
            if !placeFood() {
                fatalError("cannot place new food")
            }
        }
        snakePos = newSnakePos
    }
}
