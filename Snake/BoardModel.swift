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
    case snake(fragment: Int, wrapCount: Int)
    case food

    var id: Self {
        self
    }

    var grow: Cell {
        if case let .snake(fragment: frag, wrapCount: _) = self {
            return .snake(fragment: frag + 1, wrapCount: 0)
        } else {
            fatalError("cell expected to contain snake")
        }
    }
    
    mutating func bumpWrapCount() {
        if case let .snake(fragment: frag, wrapCount: c) = self {
            self = .snake(fragment: frag, wrapCount: c + 1)
        } else {
            fatalError("cell expected to contain snake")
        }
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
    @Published private(set) var gameOver = false

    init(rows: Int, cols: Int) {
        self.rows = rows
        self.cols = cols
        grid = Self.emptyGrid(rows: rows, cols: cols)
        let r = rows / 2
        let c = cols / 2
        snakePos = (r, c)
        grid[r][c] = .snake(fragment: 0, wrapCount: 0)

        guard placeFood() else {
            fatalError("Cannot place food")
        }
    }

    var flatGrid: [Cell] {
        grid.flatMap { $0 }
    }
    
    var fullBoard: Bool {
        emptyCellCount == 0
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
        guard !gameOver else { return }
        paused = true
        tearDownTimer()
    }

    func resume() {
        guard !gameOver else { return }
        paused = false
        startTimer()
    }
    
    private func endGame() {
        gameOver = true
        tearDownTimer()
    }
    
    func restartGame() {
        paused = false
        gameOver = false
        eatCount = 0
        
        grid = Self.emptyGrid(rows: rows, cols: cols)
        let r = rows / 2
        let c = cols / 2
        snakePos = (r, c)
        grid[r][c] = .snake(fragment: 0, wrapCount: 0)

        guard placeFood() else {
            fatalError("Cannot place food")
        }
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
        // reject change to previous snake fragment
        if let next = nextSnakePos(to: snakePos) {
            let (r, c) = wrapPosition(
                row: snakePos.row + dir.diff.row,
                col: snakePos.col + dir.diff.col
            )
            if (r,c) == next {
                // reject change
                return
            }
        }
        currentDirection = dir
    }

    func move() {
        guard !paused && !gameOver else { return }
        let diff = currentDirection.diff

        let (r, c) = snakePos
        let newSnakePos = wrapPosition(
            row: r + diff.row,
            col: c + diff.col)
        
        guard
            grid.indices.contains(newSnakePos.row)
                && grid[newSnakePos.row].indices.contains(newSnakePos.col)
        else {
            return
        }
        
        let snakeHead = grid[snakePos.row][snakePos.col]
        let newPosContent = grid[newSnakePos.row][newSnakePos.col]
        
        if case .food = newPosContent {
            eatCount += 1
            grid[newSnakePos.row][newSnakePos.col] = snakeHead.grow
            if !placeFood() {
                endGame()
                return
            }
        } else {
            // move whole snake
            if case Cell.snake(fragment: let frag, _) = newPosContent, frag != 0 {
                // snake bites itself
                // game over
                endGame()
                return
            }
            let snake = allSnakePos().map { (pos: $0, cell: grid[$0.row][$0.col]) }
            
            var targetPos = newSnakePos
            for p in snake {
                grid[targetPos.row][targetPos.col] = p.cell
                if !adjacent(p.pos, targetPos) {
                    grid[targetPos.row][targetPos.col].bumpWrapCount()
                }
                targetPos = p.pos
            }
            let lastPos = snake.last!.pos
            if lastPos != newSnakePos {
                grid.makeEmpty(row: lastPos.row, col: lastPos.col)
            }
        }
        snakePos = newSnakePos
    }
    
    private func allSnakePos() -> [(row: Int, col: Int)] {
        
        var pos = snakePos
        var allPos: [(row: Int, col: Int)] = [pos]
        
        while let next = nextSnakePos(to: pos) {
            allPos.append(next)
            pos = next
        }
        return allPos
    }
    
    private func nextSnakePos(to pos: (row: Int, col: Int)) -> (row: Int, col: Int)? {
        guard case let Cell.snake(fragment: frag, _) = grid[pos.row][pos.col] else { fatalError("expected snake at \(pos)") }
        
        if frag == 0 {
            // this is the end of snake
            return nil
        }
        
        let diffs: [(row: Int, col: Int)] = [(-1, 0), (1, 0), (0, 1), (0, -1)]
        for diff in diffs {
            let (r, c) = wrapPosition(
                row: pos.row + diff.row,
                col: pos.col + diff.col)
            
            if grid.indices.contains(r) && grid[r].indices.contains(c) {
                if case let Cell.snake(fragment: frag2, _) = grid[r][c] {
                    if frag2 == frag - 1 {
                        return (r, c)
                    }
                }
            }
        }
        return nil
    }
    
    private func wrapPosition(row r: Int, col c: Int) -> (row: Int, col: Int) {
        let r2: Int
        if r == -1 {
            r2 = rows - 1
        } else if r == rows {
            r2 = 0
        } else {
            r2 = r
        }
        
        let c2: Int
        if c == -1 {
            c2 = cols - 1
        } else if c == cols {
            c2 = 0
        } else {
            c2 = c
        }
        return (r2, c2)
    }
    
    private func adjacent(_ p1: (row: Int, col: Int), _ p2: (row: Int, col: Int)) -> Bool {
        (p1.col == p2.col && (abs(p1.row - p2.row) == 1))
        || (p1.row == p2.row && (abs(p1.col - p2.col) == 1))
    }
}

extension Array {
    mutating func makeEmpty(row: Int, col: Int) where Self.Element == Array<Cell>  {
        self[row][col] = .empty(row: row, col: col)
    }
}
