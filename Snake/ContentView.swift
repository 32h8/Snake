//
//  ContentView.swift
//  Snake
//
//  Created by Maciej Matyasik on 05/02/2025.
//

import SwiftUI

struct ContentView: View {

    @StateObject private var boardModel = BoardModel(rows: 20, cols: 10)
    @Environment(\.scenePhase) private var scenePhase
    
    var body: some View {
        VStack {
            Text("score: \(boardModel.eatCount)")
            BoardView(model: boardModel)
                .overlay {
                    if boardModel.gameOver {
                        Color.red
                            .opacity(0.3)
                        VStack {
                            Text("GAME OVER")
                                .font(.title)
                                .fontWeight(.bold)
                            if boardModel.fullBoard {
                                Text("full board")
                                    .font(.title2)
                                    .fontWeight(.bold)
                            }
                            restartButton
                                .padding(.top)
                        }
                    }
                }
            VStack {
                directionButtons
                    .padding(.top)
                if boardModel.paused {
                    resumeButton
                } else {
                    pauseButton
                }
            }
        }
        .onAppear {
            boardModel.resume()
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .inactive {
                print("Inactive")
                boardModel.pause()
            } else if newPhase == .active {
                print("Active")
            } else if newPhase == .background {
                print("Background")
            }
        }
    }
    
    var restartButton: some View {
        Button {
            boardModel.restartGame()
        } label: {
            Label("Restart", systemImage: "repeat")
        }
        .font(.largeTitle)
    }

    var pauseButton: some View {
        Button {
            boardModel.pause()
        } label: {
            Image(systemName: "pause.fill")
        }
        .font(.largeTitle)
    }
    
    var resumeButton: some View {
        Button {
            boardModel.resume()
        } label: {
            Image(systemName: "play.fill")
        }
        .font(.largeTitle)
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
            .padding(5)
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
