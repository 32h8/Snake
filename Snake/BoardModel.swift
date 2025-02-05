//
//  BoardModel.swift
//  Snake
//
//  Created by Maciej Matyasik on 05/02/2025.
//
import SwiftUI
import Combine

enum Cell: Hashable, Identifiable {
    case empty(row: Int, col: Int)
    case snake(fragment: Int)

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
    var snakePos: (row: Int, col: Int)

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

        grid[newSnakePos.row][newSnakePos.col] = snake
        snakePos = newSnakePos
    }
}
