//
//  ContentView.swift
//  Test 1
//
//  Created by Khuong Duy Pham on 4/5/26.
//

import SwiftUI

enum GameState {
    case idle, playing, gameOver
}

struct Pipe: Identifiable {
    let id = UUID()
    var x: CGFloat
    let gapCenterY: CGFloat
    var scored = false

    static let width: CGFloat = 65
    static let gap: CGFloat = 155
}

struct ContentView: View {
    @State private var screenSize: CGSize = .zero
    @State private var birdY: CGFloat = 300
    @State private var birdVelocity: CGFloat = 0
    @State private var pipes: [Pipe] = []
    @State private var score = 0
    @AppStorage("flappyBestScore") private var bestScore = 0
    @State private var gameState: GameState = .idle
    @State private var gameTimer: Timer?
    @State private var frameCount = 0

    private let gravity: CGFloat = 0.5
    private let jumpVelocity: CGFloat = -9.5
    private let pipeSpeed: CGFloat = 3.0
    private let birdCenterX: CGFloat = 90
    private let birdRadius: CGFloat = 18
    private let groundHeight: CGFloat = 90

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Canvas { context, size in
                    drawBackground(context, size)
                    drawPipes(context, size)
                    drawGround(context, size)
                    drawBird(context, size)
                }

                if gameState == .playing || gameState == .gameOver {
                    Text("\(score)")
                        .font(.system(size: 64, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.4), radius: 3, x: 1, y: 2)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .padding(.top, 60)
                        .allowsHitTesting(false)
                }

                switch gameState {
                case .idle:
                    StartOverlay()
                case .gameOver:
                    GameOverOverlay(score: score, bestScore: bestScore)
                case .playing:
                    EmptyView()
                }
            }
            .onAppear {
                screenSize = geo.size
                birdY = geo.size.height / 2
            }
        }
        .onTapGesture {
            handleTap()
        }
        .ignoresSafeArea()
    }

    // MARK: - Canvas Drawing

    private func drawBackground(_ context: GraphicsContext, _ size: CGSize) {
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(colors: [Color(red: 0.35, green: 0.65, blue: 0.95), Color(red: 0.6, green: 0.85, blue: 1.0)]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: size.height)
            )
        )
    }

    private func drawPipes(_ context: GraphicsContext, _ size: CGSize) {
        let bodyColor = Color(red: 0.22, green: 0.72, blue: 0.22)
        let capColor  = Color(red: 0.30, green: 0.82, blue: 0.30)
        let edgeColor = Color(red: 0.15, green: 0.55, blue: 0.15)
        let groundY   = size.height - groundHeight
        let capH: CGFloat = 26
        let capW = Pipe.width + 12

        for pipe in pipes {
            let gapTop    = pipe.gapCenterY - Pipe.gap / 2
            let gapBottom = pipe.gapCenterY + Pipe.gap / 2

            // Top pipe
            if gapTop > 0 {
                context.fill(Path(CGRect(x: pipe.x, y: 0, width: Pipe.width, height: gapTop)),
                             with: .color(bodyColor))
                context.fill(Path(CGRect(x: pipe.x + Pipe.width - 8, y: 0, width: 8, height: gapTop)),
                             with: .color(edgeColor.opacity(0.4)))
                let capRect = CGRect(x: pipe.x - 6, y: gapTop - capH, width: capW, height: capH)
                context.fill(RoundedRectangle(cornerRadius: 3).path(in: capRect), with: .color(capColor))
                context.fill(Path(CGRect(x: pipe.x - 6 + capW - 8, y: gapTop - capH, width: 8, height: capH)),
                             with: .color(edgeColor.opacity(0.4)))
            }

            // Bottom pipe
            let bottomH = max(0, groundY - gapBottom)
            if bottomH > 0 {
                context.fill(Path(CGRect(x: pipe.x, y: gapBottom, width: Pipe.width, height: bottomH)),
                             with: .color(bodyColor))
                context.fill(Path(CGRect(x: pipe.x + Pipe.width - 8, y: gapBottom, width: 8, height: bottomH)),
                             with: .color(edgeColor.opacity(0.4)))
                let capRect = CGRect(x: pipe.x - 6, y: gapBottom, width: capW, height: capH)
                context.fill(RoundedRectangle(cornerRadius: 3).path(in: capRect), with: .color(capColor))
                context.fill(Path(CGRect(x: pipe.x - 6 + capW - 8, y: gapBottom, width: 8, height: capH)),
                             with: .color(edgeColor.opacity(0.4)))
            }
        }
    }

    private func drawGround(_ context: GraphicsContext, _ size: CGSize) {
        let groundY = size.height - groundHeight
        context.fill(
            Path(CGRect(x: 0, y: groundY, width: size.width, height: groundHeight)),
            with: .color(Color(red: 0.48, green: 0.76, blue: 0.28))
        )
        context.fill(
            Path(CGRect(x: 0, y: groundY, width: size.width, height: 12)),
            with: .color(Color(red: 0.58, green: 0.86, blue: 0.36))
        )
    }

    private func drawBird(_ context: GraphicsContext, _ size: CGSize) {
        var ctx = context
        ctx.translateBy(x: birdCenterX, y: birdY)
        ctx.rotate(by: .degrees(min(max(Double(birdVelocity) * 3.5, -30), 80)))

        let r = birdRadius

        // Body
        ctx.fill(
            Path(ellipseIn: CGRect(x: -r, y: -r, width: r * 2, height: r * 2)),
            with: .linearGradient(
                Gradient(colors: [Color(red: 1, green: 0.92, blue: 0.2), Color(red: 1, green: 0.68, blue: 0)]),
                startPoint: CGPoint(x: -r, y: -r),
                endPoint: CGPoint(x: r, y: r)
            )
        )
        // Wing
        ctx.fill(Path(ellipseIn: CGRect(x: -r * 0.22, y: r * 0.1, width: r * 0.72, height: r * 0.42)),
                 with: .color(Color(red: 1, green: 0.8, blue: 0.05)))
        // Eye white
        ctx.fill(Path(ellipseIn: CGRect(x: r * 0.16, y: -r * 0.48, width: r * 0.55, height: r * 0.55)),
                 with: .color(.white))
        // Pupil
        ctx.fill(Path(ellipseIn: CGRect(x: r * 0.34, y: -r * 0.35, width: r * 0.26, height: r * 0.26)),
                 with: .color(.black))
        // Beak
        var beak = Path()
        beak.move(to: CGPoint(x: r * 0.48, y: -r * 0.04))
        beak.addLine(to: CGPoint(x: r * 1.08, y: -r * 0.22))
        beak.addLine(to: CGPoint(x: r * 1.08, y: r * 0.2))
        beak.closeSubpath()
        ctx.fill(beak, with: .color(Color(red: 1.0, green: 0.52, blue: 0.08)))
    }

    // MARK: - Game Logic

    private func handleTap() {
        switch gameState {
        case .idle:     startGame()
        case .playing:  birdVelocity = jumpVelocity
        case .gameOver: resetGame()
        }
    }

    private func startGame() {
        pipes = []
        frameCount = 0
        birdVelocity = jumpVelocity
        gameState = .playing
        startGameLoop()
    }

    private func resetGame() {
        stopGameLoop()
        pipes = []
        score = 0
        frameCount = 0
        birdY = screenSize.height / 2
        birdVelocity = 0
        gameState = .idle
    }

    private func startGameLoop() {
        stopGameLoop()
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { _ in gameLoop() }
        RunLoop.main.add(timer, forMode: .common)
        gameTimer = timer
    }

    private func stopGameLoop() {
        gameTimer?.invalidate()
        gameTimer = nil
    }

    private func gameLoop() {
        guard gameState == .playing else { return }

        // Physics
        birdVelocity += gravity
        birdY += birdVelocity

        // Move & cull pipes
        for i in pipes.indices { pipes[i].x -= pipeSpeed }
        pipes.removeAll { $0.x < -(Pipe.width + 20) }

        // Spawn a pipe pair every 90 frames (~1.5 s)
        frameCount += 1
        if frameCount % 90 == 0 { spawnPipe() }

        // Score when bird clears a pipe pair
        for i in pipes.indices where !pipes[i].scored {
            if pipes[i].x + Pipe.width < birdCenterX - birdRadius {
                pipes[i].scored = true
                score += 1
            }
        }

        if checkCollision() { triggerGameOver() }
    }

    private func spawnPipe() {
        let margin    = screenSize.height * 0.18
        let groundY   = screenSize.height - groundHeight
        let minCenter = margin + Pipe.gap / 2
        let maxCenter = groundY - Pipe.gap / 2 - margin
        guard minCenter < maxCenter else { return }
        pipes.append(Pipe(x: screenSize.width + 10,
                          gapCenterY: CGFloat.random(in: minCenter...maxCenter)))
    }

    private func checkCollision() -> Bool {
        let top     = birdY - birdRadius
        let bottom  = birdY + birdRadius
        let left    = birdCenterX - birdRadius
        let right   = birdCenterX + birdRadius
        let groundY = screenSize.height - groundHeight

        if bottom >= groundY || top <= 0 { return true }

        for pipe in pipes {
            let gapTop    = pipe.gapCenterY - Pipe.gap / 2
            let gapBottom = pipe.gapCenterY + Pipe.gap / 2
            if right > pipe.x + 3 && left < pipe.x + Pipe.width - 3 {
                if top < gapTop || bottom > gapBottom { return true }
            }
        }
        return false
    }

    private func triggerGameOver() {
        stopGameLoop()
        bestScore = max(bestScore, score)
        gameState = .gameOver
    }
}

// MARK: - Overlays

struct StartOverlay: View {
    var body: some View {
        VStack(spacing: 16) {
            Text("Flappy Bird")
                .font(.system(size: 46, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.4), radius: 4)
            Text("Tap to Start")
                .font(.system(size: 22, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.9))
                .padding(.horizontal, 28)
                .padding(.vertical, 10)
                .background(Capsule().fill(.black.opacity(0.25)))
        }
    }
}

struct GameOverOverlay: View {
    let score: Int
    let bestScore: Int

    var body: some View {
        VStack(spacing: 14) {
            Text("Game Over")
                .font(.system(size: 44, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.4), radius: 4)
            VStack(spacing: 6) {
                Text("Score: \(score)")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("Best: \(bestScore)")
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundStyle(.yellow)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 32)
            .background(RoundedRectangle(cornerRadius: 14).fill(.black.opacity(0.3)))
            Text("Tap to Restart")
                .font(.system(size: 18, design: .rounded))
                .foregroundStyle(.white.opacity(0.7))
                .padding(.top, 6)
        }
    }
}

#Preview {
    ContentView()
}
