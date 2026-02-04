//
//  BoardView.swift
//  Snake
//
//  Created by Maciej Matyasik on 05/02/2025.
//

import SwiftUI

struct BoardView: View {
    @ObservedObject var model: BoardModel

    let animateSnake = true
    let showFragmentNumbers = false
    let cellSize: CGFloat = 22
    let cellSpacing: CGFloat = 0

    private func columns() -> [GridItem] {
        let item = GridItem(.fixed(cellSize), spacing: cellSpacing)
        return Array(repeating: item, count: model.cols)
    }

    var body: some View {
        LazyVGrid(
            columns: columns(),
            alignment: .center,
            spacing: cellSpacing
        ) {
            ForEach(model.flatGrid) { cell in
                switch cell {
                case .empty:
                    emptyCell
                case .snake(fragment: let frag, _):
                    Rectangle()
                        .fill(.yellow)
                        .frame(width: cellSize, height: cellSize)
                        .overlay {
                            if showFragmentNumbers {
                                Text("\(frag)")
                                    .monospacedDigit()
                                    .scaledToFit()
                                    .minimumScaleFactor(0.5)
                                    .lineLimit(1)
                            }
                        }
                        .transaction { transaction in
                            if !animateSnake {
                                transaction.disablesAnimations = true
                                transaction.animation = .none
                            }
                        }
                case .food:
                    foodCell
                }
            }
        }
        .fixedSize()
        .padding(1)
        .clipped()
        .background {
            Rectangle().stroke(.black, lineWidth: 3)
        }
    }

    var emptyCell: some View {
        Rectangle()
            .fill(.clear)
            .frame(width: cellSize, height: cellSize)
            .transaction { transaction in
                transaction.disablesAnimations = true
                transaction.animation = .none
            }
    }

    var foodCell: some View {
        Rectangle()
            .fill(.red)
            .frame(width: cellSize, height: cellSize)
            .transaction { transaction in
                transaction.disablesAnimations = true
                transaction.animation = .none
            }
    }
}

#Preview {
    BoardView(model: .previewModel())
}
