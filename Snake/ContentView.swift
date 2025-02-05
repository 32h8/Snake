//
//  ContentView.swift
//  Snake
//
//  Created by Maciej Matyasik on 05/02/2025.
//

import SwiftUI

struct ContentView: View {

    @StateObject private var boardModel = BoardModel(rows: 20, cols: 10)

    var body: some View {
        VStack {
            BoardView(model: boardModel)
            directionButtons
                .padding(.top)
        }
        .onAppear {
            boardModel.startTimer()
        }
    }

    var directionButtons: some View {
        HStack {
            Group {
                buttonLeft
                buttonRight
                buttonUp
                buttonDown
            }
            .font(.largeTitle)
        }
    }

    var buttonLeft: some View {
        Button {
            boardModel.changeDirectionTo(.left)
        } label: {
            Image(systemName: "arrowshape.left.fill")
        }
    }

    var buttonRight: some View {
        Button {
            boardModel.changeDirectionTo(.right)
        } label: {
            Image(systemName: "arrowshape.right.fill")
        }
    }

    var buttonUp: some View {
        Button {
            boardModel.changeDirectionTo(.up)
        } label: {
            Image(systemName: "arrowshape.up.fill")
        }
    }

    var buttonDown: some View {
        Button {
            boardModel.changeDirectionTo(.down)
        } label: {
            Image(systemName: "arrowshape.down.fill")
        }
    }
}

#Preview {
    ContentView()
}
