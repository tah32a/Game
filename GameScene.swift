// GameScene.swift - Mirror Maze Game Logic
// Hanterar spellogik, spelarrörelse och kollision
import SpriteKit

class GameScene: SKScene {
    // Referens till GameState (SwiftUI state)
    weak var gameState: GameState?
    
    // Spelare och mål
    private var player1: SKShapeNode!      // Normal spelare (blå)
    private var player2: SKShapeNode!      // Spegelspelare (röd)
    private var goal1: SKShapeNode!        // Mål för spelare 1 (ljusblå)
    private var goal2: SKShapeNode!        // Mål för spelare 2 (ljusröd)
    
    // Nivådata och rutnät
    private var currentLevel: Level!
    private var tileSize: CGFloat = 30
    private var gridOffsetX: CGFloat = 0
    private var gridOffsetY: CGFloat = 0
    
    // Spelarpositioner (i rutnätskoordinater)
    private var player1Pos = GridPosition(x: 0, y: 0)
    private var player2Pos = GridPosition(x: 0, y: 0)
    
    // MARK: - Setup
    override func didMove(to view: SKView) {
        // Sätt svart bakgrund
        backgroundColor = .black
        
        // Ladda nivå
        currentLevel = Level.level1()
        
        // Beräkna rutnätsstorlek och offset för centrering
        calculateGridLayout()
        
        // Rita nivån
        drawLevel()
        
        // Skapa spelare och mål
        createPlayers()
        createGoals()
        
        // Lägg till svepgester
        addSwipeGestures()
        
        // Lyssna på reset-notification
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(resetGame),
            name: .resetGame,
            object: nil
        )
    }
    
    // MARK: - Grid Layout
    private func calculateGridLayout() {
        let cols = currentLevel.cols
        let rows = currentLevel.rows
        
        // Beräkna total bredd och höjd
        let totalWidth = CGFloat(cols) * tileSize
        let totalHeight = CGFloat(rows) * tileSize
        
        // Centrera rutnätet på skärmen
        gridOffsetX = (size.width - totalWidth) / 2
        gridOffsetY = (size.height - totalHeight) / 2
    }
    
    // MARK: - Draw Level
    private func drawLevel() {
        // Rita alla rutor i nivån
        for row in 0..<currentLevel.rows {
            for col in 0..<currentLevel.cols {
                let tile = currentLevel.grid[row][col]
                
                // Beräkna position
                let x = gridOffsetX + CGFloat(col) * tileSize
                let y = gridOffsetY + CGFloat(currentLevel.rows - 1 - row) * tileSize
                
                // Rita vägg om tile == 1
                if tile == 1 {
                    let wall = SKShapeNode(rectOf: CGSize(width: tileSize - 2, height: tileSize - 2))
                    wall.position = CGPoint(x: x + tileSize/2, y: y + tileSize/2)
                    wall.fillColor = .darkGray
                    wall.strokeColor = .gray
                    wall.lineWidth = 1
                    addChild(wall)
                }
                
                // Spara startpositioner
                if tile == 2 {
                    player1Pos = GridPosition(x: col, y: row)
                }
                if tile == 3 {
                    player2Pos = GridPosition(x: col, y: row)
                }
            }
        }
    }
    
    // MARK: - Create Players
    private func createPlayers() {
        let radius = tileSize / 3
        
        // Spelare 1 (blå)
        player1 = SKShapeNode(circleOfRadius: radius)
        player1.fillColor = .cyan
        player1.strokeColor = .white
        player1.lineWidth = 2
        player1.position = gridToScreen(player1Pos)
        addChild(player1)
        
        // Spelare 2 (röd)
        player2 = SKShapeNode(circleOfRadius: radius)
        player2.fillColor = .systemPink
        player2.strokeColor = .white
        player2.lineWidth = 2
        player2.position = gridToScreen(player2Pos)
        addChild(player2)
    }
    
    // MARK: - Create Goals
    private func createGoals() {
        let radius = tileSize / 3
        
        // Hitta målpositioner i nivån
        for row in 0..<currentLevel.rows {
            for col in 0..<currentLevel.cols {
                let tile = currentLevel.grid[row][col]
                
                if tile == 4 {
                    // Mål 1 (ljusblå ring)
                    goal1 = SKShapeNode(circleOfRadius: radius)
                    goal1.fillColor = .clear
                    goal1.strokeColor = .cyan
                    goal1.lineWidth = 3
                    goal1.alpha = 0.5
                    goal1.position = gridToScreen(GridPosition(x: col, y: row))
                    addChild(goal1)
                }
                
                if tile == 5 {
                    // Mål 2 (ljusröd ring)
                    goal2 = SKShapeNode(circleOfRadius: radius)
                    goal2.fillColor = .clear
                    goal2.strokeColor = .systemPink
                    goal2.lineWidth = 3
                    goal2.alpha = 0.5
                    goal2.position = gridToScreen(GridPosition(x: col, y: row))
                    addChild(goal2)
                }
            }
        }
    }
    
    // MARK: - Swipe Gestures
    private func addSwipeGestures() {
        let directions: [UISwipeGestureRecognizer.Direction] = [.up, .down, .left, .right]
        
        for direction in directions {
            let swipe = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipe(_:)))
            swipe.direction = direction
            view?.addGestureRecognizer(swipe)
        }
    }
    
    @objc private func handleSwipe(_ gesture: UISwipeGestureRecognizer) {
        // Ignorera swipes om spelet är vunnet
        guard gameState?.hasWon == false else { return }
        
        var dx1 = 0, dy1 = 0  // Spelare 1 riktning
        var dx2 = 0, dy2 = 0  // Spelare 2 riktning (spegelvänd)
        
        switch gesture.direction {
        case .up:
            dy1 = -1   // Uppåt i rutnät = minska y
            dy2 = 1    // Spegel = nedåt
        case .down:
            dy1 = 1
            dy2 = -1
        case .left:
            dx1 = -1
            dx2 = 1    // Spegel = höger
        case .right:
            dx1 = 1
            dx2 = -1   // Spegel = vänster
        default:
            break
        }
        
        // Försök flytta spelarna
        movePlayer(player: 1, dx: dx1, dy: dy1)
        movePlayer(player: 2, dx: dx2, dy: dy2)
        
        // Öka antal drag
        Task { @MainActor in
            gameState?.incrementMoves()
        }
        
        // Kolla vinst
        checkWin()
    }
    
    // MARK: - Move Player
    private func movePlayer(player: Int, dx: Int, dy: Int) {
        // Välj rätt spelare
        var pos = player == 1 ? player1Pos : player2Pos
        let node = player == 1 ? player1 : player2
        
        // Beräkna ny position
        let newX = pos.x + dx
        let newY = pos.y + dy
        
        // Kolla om positionen är giltig (inte vägg, inte utanför)
        guard isValidPosition(x: newX, y: newY) else {
            // Spela studsanimation om spelaren träffar vägg
            playBounceAnimation(node: node!, direction: (dx, dy))
            return
        }
        
        // Uppdatera position
        pos = GridPosition(x: newX, y: newY)
        if player == 1 {
            player1Pos = pos
        } else {
            player2Pos = pos
        }
        
        // Animera rörelse
        let moveAction = SKAction.move(to: gridToScreen(pos), duration: 0.2)
        moveAction.timingMode = .easeInEaseOut
        node?.run(moveAction)
    }
    
    // MARK: - Validation
    private func isValidPosition(x: Int, y: Int) -> Bool {
        // Kolla om utanför rutnät
        guard x >= 0, x < currentLevel.cols, y >= 0, y < currentLevel.rows else {
            return false
        }
        
        // Kolla om vägg
        let tile = currentLevel.grid[y][x]
        return tile != 1
    }
    
    // MARK: - Check Win
    private func checkWin() {
        // Hitta målpositioner
        var goal1Pos: GridPosition?
        var goal2Pos: GridPosition?
        
        for row in 0..<currentLevel.rows {
            for col in 0..<currentLevel.cols {
                let tile = currentLevel.grid[row][col]
                if tile == 4 {
                    goal1Pos = GridPosition(x: col, y: row)
                }
                if tile == 5 {
                    goal2Pos = GridPosition(x: col, y: row)
                }
            }
        }
        
        // Kolla om båda spelarna är på sina mål
        if let g1 = goal1Pos, let g2 = goal2Pos {
            if player1Pos == g1 && player2Pos == g2 {
                // VINST!
                playWinAnimation()
                Task { @MainActor in
                    gameState?.setWin()
                }
            }
        }
    }
    
    // MARK: - Animations
    private func playBounceAnimation(node: SKShapeNode, direction: (Int, Int)) {
        // Liten studs i riktning som spelaren försökte gå
        let dx = CGFloat(direction.0) * 5
        let dy = CGFloat(direction.1) * 5
        
        let bounce = SKAction.sequence([
            SKAction.moveBy(x: dx, y: -dy, duration: 0.1),
            SKAction.moveBy(x: -dx, y: dy, duration: 0.1)
        ])
        node.run(bounce)
    }
    
    private func playWinAnimation() {
        // Skala upp spelarna
        let scaleUp = SKAction.scale(to: 1.3, duration: 0.3)
        scaleUp.timingMode = .easeOut
        
        let scaleDown = SKAction.scale(to: 1.0, duration: 0.2)
        
        let pulse = SKAction.sequence([scaleUp, scaleDown])
        
        player1.run(pulse)
        player2.run(pulse)
        
        // Lägg till partiklar
        addWinParticles()
    }
    
    private func addWinParticles() {
        // Enkla stjärnpartiklar runt spelarna
        for _ in 0..<20 {
            let star = SKShapeNode(circleOfRadius: 3)
            star.fillColor = .yellow
            star.position = player1.position
            star.alpha = 0
            addChild(star)
            
            let randomX = CGFloat.random(in: -50...50)
            let randomY = CGFloat.random(in: -50...50)
            
            let moveAndFade = SKAction.group([
                SKAction.moveBy(x: randomX, y: randomY, duration: 1.0),
                SKAction.sequence([
                    SKAction.fadeIn(withDuration: 0.2),
                    SKAction.fadeOut(withDuration: 0.8)
                ])
            ])
            
            star.run(SKAction.sequence([moveAndFade, SKAction.removeFromParent()]))
        }
        
        // Samma för spelare 2
        for _ in 0..<20 {
            let star = SKShapeNode(circleOfRadius: 3)
            star.fillColor = .yellow
            star.position = player2.position
            star.alpha = 0
            addChild(star)
            
            let randomX = CGFloat.random(in: -50...50)
            let randomY = CGFloat.random(in: -50...50)
            
            let moveAndFade = SKAction.group([
                SKAction.moveBy(x: randomX, y: randomY, duration: 1.0),
                SKAction.sequence([
                    SKAction.fadeIn(withDuration: 0.2),
                    SKAction.fadeOut(withDuration: 0.8)
                ])
            ])
            
            star.run(SKAction.sequence([moveAndFade, SKAction.removeFromParent()]))
        }
    }
    
    // MARK: - Reset Game
    @objc private func resetGame() {
        // Ta bort alla barn
        removeAllChildren()
        
        // Ladda om nivån
        currentLevel = Level.level1()
        calculateGridLayout()
        drawLevel()
        createPlayers()
        createGoals()
    }
    
    // MARK: - Helper Functions
    private func gridToScreen(_ pos: GridPosition) -> CGPoint {
        let x = gridOffsetX + CGFloat(pos.x) * tileSize + tileSize / 2
        let y = gridOffsetY + CGFloat(currentLevel.rows - 1 - pos.y) * tileSize + tileSize / 2
        return CGPoint(x: x, y: y)
    }
}

// MARK: - Grid Position
struct GridPosition: Equatable {
    var x: Int
    var y: Int
}
