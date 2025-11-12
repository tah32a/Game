// ContentView.swift - Mirror Maze Game
// SwiftUI wrapper för SpriteKit-spelet
import SwiftUI
import SpriteKit

struct ContentView: View {
    // State för att hålla koll på antal drag och restart
    @StateObject private var gameState = GameState()
    
    var body: some View {
        ZStack {
            // Bakgrund
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header med statistik
                HeaderView(moves: gameState.moves)
                    .padding(.top, 20)
                
                // Spelscenen (SpriteKit)
                SpriteView(scene: createGameScene())
                    .ignoresSafeArea()
                
                // Restart-knapp
                RestartButton {
                    gameState.reset()
                }
                .padding(.bottom, 40)
            }
            
            // Vinstmeddelande overlay
            if gameState.hasWon {
                WinOverlay(moves: gameState.moves) {
                    gameState.reset()
                }
            }
        }
    }
    
    // Skapa GameScene med rätt storlek och koppla till gameState
    private func createGameScene() -> GameScene {
        let scene = GameScene()
        scene.size = CGSize(width: 390, height: 844) // iPhone storlek
        scene.scaleMode = .aspectFill
        scene.gameState = gameState
        return scene
    }
}

// MARK: - Game State (observerbar state för SwiftUI)
@MainActor
class GameState: ObservableObject {
    @Published var moves: Int = 0
    @Published var hasWon: Bool = false
    
    func incrementMoves() {
        moves += 1
    }
    
    func setWin() {
        hasWon = true
    }
    
    func reset() {
        moves = 0
        hasWon = false
        // Notifiera GameScene att starta om
        NotificationCenter.default.post(name: .resetGame, object: nil)
    }
}

// Notification för reset
extension Notification.Name {
    static let resetGame = Notification.Name("resetGame")
}

// MARK: - Header View
struct HeaderView: View {
    let moves: Int
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Mirror Maze")
                    .font(.title.bold())
                    .foregroundColor(.white)
                Text("Få båda till sina mål")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text("Drag")
                    .font(.caption)
                    .foregroundColor(.gray)
                Text("\(moves)")
                    .font(.title2.bold())
                    .foregroundColor(.cyan)
            }
        }
        .padding(.horizontal, 20)
    }
}

// MARK: - Restart Button
struct RestartButton: View {
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: "arrow.clockwise.circle.fill")
                Text("Restart")
            }
            .font(.headline)
            .foregroundColor(.white)
            .padding(.horizontal, 30)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .fill(Color.blue.opacity(0.3))
                    .overlay(
                        Capsule()
                            .stroke(Color.blue, lineWidth: 2)
                    )
            )
        }
    }
}

// MARK: - Win Overlay
struct WinOverlay: View {
    let moves: Int
    let onRestart: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.8)
                .ignoresSafeArea()
            
            VStack(spacing: 30) {
                // Konfetti-ikon
                Image(systemName: "star.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.yellow)
                    .scaleEffect(1.2)
                
                Text("Du vann! 🎉")
                    .font(.largeTitle.bold())
                    .foregroundColor(.white)
                
                Text("Antal drag: \(moves)")
                    .font(.title2)
                    .foregroundColor(.cyan)
                
                Button(action: onRestart) {
                    Text("Spela igen")
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 15)
                        .background(
                            Capsule()
                                .fill(Color.green)
                        )
                }
                .padding(.top, 20)
            }
            .padding(40)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.gray.opacity(0.2))
                    .blur(radius: 20)
            )
        }
    }
}
