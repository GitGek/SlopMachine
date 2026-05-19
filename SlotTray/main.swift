import Cocoa
import Network
import WebKit
import AudioToolbox
import AVFoundation

class PopupWindow: NSWindow {
    var webView: WKWebView!
    var dismissTimer: Timer?

    convenience init(url: String, isVideo: Bool = false, autoDismiss: TimeInterval = 0) {
        let closeBarHeight: CGFloat = isVideo ? 26 : 0
        let contentSize: NSSize = isVideo ? NSSize(width: 360, height: 640) : NSSize(width: 300, height: 300)
        let totalSize = NSSize(width: contentSize.width, height: contentSize.height + closeBarHeight)

        self.init(
            contentRect: NSRect(origin: .zero, size: totalSize),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        self.isReleasedWhenClosed = false
        self.level = .floating
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = true
        self.styleMask.insert(.nonactivatingPanel)

        let container = NSView(frame: NSRect(origin: .zero, size: totalSize))
        container.wantsLayer = true
        container.layer?.cornerRadius = 20
        container.layer?.masksToBounds = true
        container.layer?.backgroundColor = NSColor.black.cgColor
        self.contentView = container

        let config = WKWebViewConfiguration()
        if isVideo {
            config.mediaTypesRequiringUserActionForPlayback = []
        }

        let webFrame = NSRect(x: 0, y: closeBarHeight, width: contentSize.width, height: contentSize.height)
        webView = WKWebView(frame: webFrame, configuration: config)
        webView.autoresizingMask = [.width, .height]
        webView.setValue(false, forKey: "drawsBackground")
        container.addSubview(webView)

        if isVideo {
            let closeBar = NSView(frame: NSRect(x: 0, y: 0, width: totalSize.width, height: closeBarHeight))
            closeBar.wantsLayer = true
            closeBar.layer?.backgroundColor = NSColor.black.cgColor
            container.addSubview(closeBar)

            let closeButton = NSButton(frame: NSRect(x: 0, y: 0, width: totalSize.width, height: closeBarHeight))
            closeButton.title = "Close"
            closeButton.bezelStyle = .inline
            closeButton.isBordered = false
            closeButton.font = NSFont.systemFont(ofSize: 12, weight: .medium)
            closeButton.contentTintColor = .white
            closeButton.target = self
            closeButton.action = #selector(closeWindow)
            closeBar.addSubview(closeButton)

            if let requestUrl = URL(string: url) {
                webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
                webView.load(URLRequest(url: requestUrl))

                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                    let js = """
                    (function() {
                        var style = document.createElement('style');
                        style.textContent = `
                            ytm-app > :not(ytm-watch),
                            .player-controls-background,
                            ytm-slim-video-metadata-section-renderer,
                            .slim-video-information-renderer,
                            ytm-comment-section-renderer,
                            ytm-item-section-renderer,
                            .related-chips-slot-wrapper,
                            ytm-engagement-panel-section-list-renderer,
                            .watch-below-the-player,
                            #below-the-player,
                            ytm-pivot-bar-renderer,
                            header, footer, #header, .mobile-topbar-header,
                            .ytm-autonav-bar, .player-controls-top,
                            .watch-action-bar, .comment-section,
                            [class*="metadata"], [class*="description"],
                            ytm-related-chip-cloud-renderer,
                            .single-column-watch-next-modern-panels {
                                display: none !important;
                            }
                            ytm-watch, .player-container, video, #player {
                                position: fixed !important;
                                top: 0 !important; left: 0 !important;
                                width: 100vw !important; height: 100vh !important;
                                z-index: 9999 !important;
                            }
                            body { overflow: hidden !important; background: #000 !important; }
                        `;
                        document.head.appendChild(style);
                        var v = document.querySelector('video');
                        if (v) { v.play(); v.muted = false; }
                    })();
                    """
                    self?.webView.evaluateJavaScript(js, completionHandler: nil)
                }
            }
        } else {
            let html = """
            <html>
            <body style="margin:0; background:#000; display:flex; align-items:center; justify-content:center; height:100vh; overflow:hidden;">
                <img src="\(url)" style="max-width:100%; max-height:100%; object-fit:contain;" />
            </body>
            </html>
            """
            webView.loadHTMLString(html, baseURL: nil)
        }

        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 800, height: 600)
        let x = screen.maxX - totalSize.width - 20
        let y = screen.maxY - totalSize.height - 20
        self.setFrameOrigin(NSPoint(x: x, y: y))

        if autoDismiss > 0 {
            dismissTimer = Timer.scheduledTimer(withTimeInterval: autoDismiss, repeats: false) { [weak self] _ in
                self?.animateOut()
            }
        }
    }

    convenience init(htmlContent: String) {
        let closeBarHeight: CGFloat = 26
        let contentSize = NSSize(width: 406, height: 450)
        let totalSize = NSSize(width: contentSize.width, height: contentSize.height + closeBarHeight)

        self.init(
            contentRect: NSRect(origin: .zero, size: totalSize),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        self.isReleasedWhenClosed = false
        self.level = .floating
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = true
        // no .nonactivatingPanel — keyboard events must reach the game

        let container = NSView(frame: NSRect(origin: .zero, size: totalSize))
        container.wantsLayer = true
        container.layer?.cornerRadius = 20
        container.layer?.masksToBounds = true
        container.layer?.backgroundColor = NSColor.black.cgColor
        self.contentView = container

        let config = WKWebViewConfiguration()
        let webFrame = NSRect(x: 0, y: closeBarHeight, width: contentSize.width, height: contentSize.height)
        webView = WKWebView(frame: webFrame, configuration: config)
        webView.autoresizingMask = [.width, .height]
        webView.setValue(false, forKey: "drawsBackground")
        container.addSubview(webView)

        let closeBar = NSView(frame: NSRect(x: 0, y: 0, width: totalSize.width, height: closeBarHeight))
        closeBar.wantsLayer = true
        closeBar.layer?.backgroundColor = NSColor.black.cgColor
        container.addSubview(closeBar)

        let closeButton = NSButton(frame: NSRect(x: 0, y: 0, width: totalSize.width, height: closeBarHeight))
        closeButton.title = "Close"
        closeButton.bezelStyle = .inline
        closeButton.isBordered = false
        closeButton.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        closeButton.contentTintColor = .white
        closeButton.target = self
        closeButton.action = #selector(closeWindow)
        closeBar.addSubview(closeButton)

        webView.loadHTMLString(htmlContent, baseURL: nil)

        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 800, height: 600)
        let x = screen.maxX - totalSize.width - 20
        let y = screen.maxY - totalSize.height - 20
        self.setFrameOrigin(NSPoint(x: x, y: y))
    }

    @objc func closeWindow() {
        animateOut()
    }

    func animateOut() {
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.3
            self.animator().alphaValue = 0
        }, completionHandler: {
            self.orderOut(nil)
            self.alphaValue = 1
        })
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var spinTimer: Timer?
    var stopTimer: Timer?
    var listener: NWListener?
    var popupWindows: [PopupWindow] = []
    var tickPlayer: AVAudioPlayer?
    var fileWatchSource: DispatchSourceFileSystemObject?

    let spinDuration: TimeInterval = 3.0
    let spinInterval: TimeInterval = 0.1
    var demoMode: Bool = false

    // Weights: probability out of 100
    // Normal: ~21% total (2% jackpot + ~1.5% each gif)
    // Demo:   ~57% total (5% jackpot + 4% each gif)
    struct PrizeWeight {
        let combo: String
        let normalWeight: Int
        let demoWeight: Int
    }

    let prizeWeights: [PrizeWeight] = [
        PrizeWeight(combo: "777", normalWeight: 2, demoWeight: 5),
        PrizeWeight(combo: "666", normalWeight: 2, demoWeight: 4),
        PrizeWeight(combo: "067", normalWeight: 2, demoWeight: 4),
        PrizeWeight(combo: "420", normalWeight: 2, demoWeight: 4),
        PrizeWeight(combo: "000", normalWeight: 2, demoWeight: 4),
        PrizeWeight(combo: "404", normalWeight: 2, demoWeight: 4),
        PrizeWeight(combo: "007", normalWeight: 1, demoWeight: 4),
        PrizeWeight(combo: "069", normalWeight: 1, demoWeight: 4),
        PrizeWeight(combo: "042", normalWeight: 1, demoWeight: 4),
        PrizeWeight(combo: "111", normalWeight: 1, demoWeight: 4),
        PrizeWeight(combo: "911", normalWeight: 2, demoWeight: 4),
        PrizeWeight(combo: "333", normalWeight: 1, demoWeight: 4),
        PrizeWeight(combo: "888", normalWeight: 1, demoWeight: 4),
        PrizeWeight(combo: "360", normalWeight: 1, demoWeight: 4),
        PrizeWeight(combo: "555", normalWeight: 2, demoWeight: 5),
    ]

    struct Prize {
        let combo: String
        let label: String
        let type: PrizeType
    }

    enum PrizeType {
        case youtubeShort
        case gif(String)
        case snake
    }

    let prizes: [Prize] = [
        Prize(combo: "777", label: "7 7 7  →  JACKPOT! Rickroll", type: .youtubeShort),
        Prize(combo: "666", label: "6 6 6  →  Devil's Productivity", type: .gif("https://media.giphy.com/media/l0HlBO7eyXzSZkJri/giphy.gif")),
        Prize(combo: "067", label: "0 6 7  →  Why Was 6 Afraid of 7?", type: .gif("https://media.giphy.com/media/abUcC21XrTyAeAJKkd/giphy.gif")),
        Prize(combo: "420", label: "4 2 0  →  Chill Mode", type: .gif("https://media.giphy.com/media/ZBQhoZC0nqknSviPqT/giphy.gif")),
        Prize(combo: "000", label: "0 0 0  →  Zero Productivity", type: .gif("https://media.giphy.com/media/JIX9t2j0ZTN9S/giphy.gif")),
        Prize(combo: "404", label: "4 0 4  →  Not Found", type: .gif("https://media.giphy.com/media/6uGhT1O4sxpi8/giphy.gif")),
        Prize(combo: "007", label: "0 0 7  →  Bond. James Bond.", type: .gif("https://media.giphy.com/media/3o6fIYxb0CXpYAEZMI/giphy.gif")),
        Prize(combo: "069", label: "0 6 9  →  Nice.", type: .gif("https://media.giphy.com/media/yJFeycRK2DB4c/giphy.gif")),
        Prize(combo: "042", label: "0 4 2  →  Answer to Everything", type: .gif("https://media.giphy.com/media/BVlWY2vMZgLG8/giphy.gif")),
        Prize(combo: "111", label: "1 1 1  →  Make a Wish", type: .gif("https://media.giphy.com/media/3o7TKSjRrfIPjeiVyM/giphy.gif")),
        Prize(combo: "911", label: "9 1 1  →  This Is Fine", type: .gif("https://media.giphy.com/media/QMHoU66sBXqqLqYvGO/giphy.gif")),
        Prize(combo: "333", label: "3 3 3  →  Half Evil", type: .gif("https://media.giphy.com/media/hqxYKGRA43R7WKTUNs/giphy.gif")),
        Prize(combo: "888", label: "8 8 8  →  Maximum Luck", type: .gif("https://media.giphy.com/media/LdOyjZ7io5Msw/giphy.gif")),
        Prize(combo: "360", label: "3 6 0  →  No Scope", type: .gif("https://media.giphy.com/media/qUlHlA7VTUxd6/giphy.gif")),
        Prize(combo: "555", label: "5 5 5  →  Snake Attack 🐍", type: .snake),
    ]

    var youtubeShorts = [
        "https://www.youtube.com/shorts/dQw4w9WgXcQ",
    ]

    static let snakeHTML = #"""
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="UTF-8">
    <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
        background: #0d0d0d;
        display: flex;
        flex-direction: column;
        align-items: center;
        justify-content: center;
        height: 100vh;
        font-family: 'Courier New', monospace;
        color: #00ff41;
        user-select: none;
        overflow: hidden;
    }
    header {
        font-size: 15px;
        letter-spacing: 5px;
        color: #00ff41;
        text-shadow: 0 0 8px #00ff41;
        margin-bottom: 5px;
        font-weight: bold;
    }
    #hud {
        font-size: 11px;
        color: #444;
        margin-bottom: 7px;
        letter-spacing: 2px;
        transition: color 0.15s;
    }
    #hud.flash { color: #00ff41; }
    .wrap { position: relative; line-height: 0; }
    canvas {
        display: block;
        border: 1px solid #1a3320;
        box-shadow: 0 0 25px rgba(0,255,65,0.12);
    }
    #overlay {
        position: absolute;
        inset: 0;
        display: flex;
        flex-direction: column;
        align-items: center;
        justify-content: center;
        background: rgba(0,0,0,0.9);
    }
    #overlay.hidden { display: none; }
    .gg {
        font-size: 18px;
        font-weight: bold;
        color: #ff3333;
        text-shadow: 0 0 12px #ff3333;
        margin-bottom: 7px;
        letter-spacing: 4px;
    }
    .msg { font-size: 12px; color: #666; margin-bottom: 18px; letter-spacing: 1px; }
    button {
        background: transparent;
        border: 1px solid #00ff41;
        color: #00ff41;
        font-family: 'Courier New', monospace;
        font-size: 11px;
        padding: 6px 16px;
        cursor: pointer;
        letter-spacing: 3px;
        transition: all 0.12s;
    }
    button:hover { background: #00ff41; color: #000; box-shadow: 0 0 10px #00ff41; }
    footer { margin-top: 6px; font-size: 9px; color: #1e1e1e; letter-spacing: 1px; }
    </style>
    </head>
    <body>
    <header>🐍 PROMPT SNAKE</header>
    <div id="hud">TOKENS: 0 &nbsp;|&nbsp; HI: 0</div>
    <div class="wrap">
        <canvas id="c" width="360" height="360"></canvas>
        <div id="overlay">
            <div class="gg" id="oTitle">SNAKE ATTACK</div>
            <div class="msg" id="oMsg">arrow keys or wasd</div>
            <button id="btn">[ START ]</button>
        </div>
    </div>
    <footer>space to restart · wasd / arrows to move</footer>
    <script>
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    const W = 360, CELL = 18, COLS = W / CELL;
    let snake, dir, nextDir, food, score, hiScore = 0, loop;

    function initGame() {
        snake = [{x:10,y:10},{x:9,y:10},{x:8,y:10}];
        dir = {x:1,y:0}; nextDir = {x:1,y:0};
        score = 0; placeFood(); updateHUD(); draw();
    }
    function placeFood() {
        do { food = {x:rand(COLS), y:rand(COLS)}; }
        while (snake.some(s => s.x===food.x && s.y===food.y));
    }
    function rand(n) { return Math.floor(Math.random()*n); }
    function updateHUD(flash) {
        const el = document.getElementById('hud');
        el.textContent = 'TOKENS: ' + score + '   HI: ' + hiScore;
        if (flash) { el.classList.add('flash'); setTimeout(()=>el.classList.remove('flash'),200); }
    }
    function tick() {
        dir = nextDir;
        const head = {x:snake[0].x+dir.x, y:snake[0].y+dir.y};
        if (head.x<0||head.x>=COLS||head.y<0||head.y>=COLS||
            snake.some(s=>s.x===head.x&&s.y===head.y)) return gameOver();
        snake.unshift(head);
        if (head.x===food.x && head.y===food.y) {
            score++; if (score>hiScore) hiScore=score;
            updateHUD(true); placeFood();
        } else { snake.pop(); }
        draw();
    }
    function draw() {
        ctx.fillStyle='#0d0d0d'; ctx.fillRect(0,0,W,W);
        ctx.strokeStyle='#131313'; ctx.lineWidth=0.5;
        for (let i=0;i<=COLS;i++) {
            ctx.beginPath(); ctx.moveTo(i*CELL,0); ctx.lineTo(i*CELL,W); ctx.stroke();
            ctx.beginPath(); ctx.moveTo(0,i*CELL); ctx.lineTo(W,i*CELL); ctx.stroke();
        }
        const fx=food.x*CELL, fy=food.y*CELL;
        ctx.save(); ctx.shadowBlur=14; ctx.shadowColor='#ffe600';
        ctx.fillStyle='#ffe600'; ctx.fillRect(fx+4,fy+4,CELL-8,CELL-8); ctx.restore();
        ctx.fillStyle='#fff7a0'; ctx.fillRect(fx+5,fy+5,3,3);
        for (let i=snake.length-1;i>=0;i--) {
            const s=snake[i], t=i/snake.length;
            const g=Math.floor(255*(1-t*0.65));
            ctx.save();
            if (i===0) { ctx.shadowBlur=10; ctx.shadowColor='#00ff41'; }
            ctx.fillStyle=i===0?'#00ff41':`rgb(0,${g},${Math.floor(65*(1-t*0.8))})`;
            ctx.fillRect(s.x*CELL+1,s.y*CELL+1,CELL-2,CELL-2); ctx.restore();
            if (i===0) {
                ctx.fillStyle='#000';
                const ex=dir.x===1?CELL-5:dir.x===-1?2:4;
                const ey1=dir.y===0?3:dir.y===1?CELL-5:2;
                const ey2=dir.y===0?CELL-6:dir.y===1?CELL-5:2;
                ctx.fillRect(s.x*CELL+ex,s.y*CELL+ey1,2,2);
                if (dir.y===0) ctx.fillRect(s.x*CELL+ex,s.y*CELL+ey2,2,2);
            }
        }
    }
    function gameOver() {
        clearInterval(loop); loop=null;
        if (score>hiScore) hiScore=score; updateHUD();
        document.getElementById('oTitle').textContent='GAME OVER';
        document.getElementById('oMsg').textContent='tokens consumed: '+score;
        document.getElementById('btn').textContent='[ PLAY AGAIN ]';
        document.getElementById('overlay').classList.remove('hidden');
    }
    function startGame() {
        document.getElementById('overlay').classList.add('hidden');
        initGame(); clearInterval(loop);
        loop = setInterval(tick, 110);
    }
    document.getElementById('btn').addEventListener('click', startGame);
    document.addEventListener('keydown', e => {
        const map={ArrowUp:{x:0,y:-1},ArrowDown:{x:0,y:1},ArrowLeft:{x:-1,y:0},ArrowRight:{x:1,y:0},
                   w:{x:0,y:-1},s:{x:0,y:1},a:{x:-1,y:0},d:{x:1,y:0}};
        const d=map[e.key];
        if (d && !(d.x===-dir.x&&d.y===-dir.y)) { nextDir=d; e.preventDefault(); }
        if ((e.key===' '||e.key==='Enter')&&!loop) startGame();
    });
    initGame();
    </script>
    </body>
    </html>
    """#

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: 80)

        if let button = statusItem.button {
            setTitle("[ - - - ]")
            button.action = #selector(handleClick(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        prepareTickSound()
        startTCPServer()
        startFileWatcher()
        print("SlopMachine running in menu bar")
    }

    func prepareTickSound() {
        let tickPath = "/System/Library/Sounds/Tink.aiff"
        let url = URL(fileURLWithPath: tickPath)
        do {
            tickPlayer = try AVAudioPlayer(contentsOf: url)
            tickPlayer?.volume = 0.15
            tickPlayer?.prepareToPlay()
        } catch {
            print("Could not load tick sound: \(error)")
        }
    }

    func startFileWatcher() {
        let triggerPath = "/tmp/slot-spin-trigger"
        FileManager.default.createFile(atPath: triggerPath, contents: nil)

        let fd = open(triggerPath, O_EVTONLY)
        guard fd >= 0 else {
            print("Could not open trigger file for watching")
            return
        }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .rename, .attrib],
            queue: .main
        )

        source.setEventHandler { [weak self] in
            print("File trigger detected")
            self?.startSpin()
        }

        source.setCancelHandler {
            close(fd)
        }

        source.resume()
        fileWatchSource = source
        print("File watcher on /tmp/slot-spin-trigger")
    }

    func playTickSound() {
        tickPlayer?.currentTime = 0
        tickPlayer?.play()
    }

    func setTitle(_ text: String) {
        guard let button = statusItem.button else { return }
        let attributed = NSAttributedString(
            string: text,
            attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .medium)
            ]
        )
        button.attributedTitle = attributed
    }

    func startTCPServer() {
        do {
            let params = NWParameters.tcp
            listener = try NWListener(using: params, on: 7778)
        } catch {
            print("Failed to create listener: \(error)")
            return
        }

        listener?.newConnectionHandler = { [weak self] connection in
            print("New connection")
            connection.start(queue: .main)
            self?.receiveLoop(connection: connection)
        }

        listener?.start(queue: .main)
        print("TCP server on port 7778")
    }

    func receiveLoop(connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            if let data = data, !data.isEmpty {
                if let text = String(data: data, encoding: .utf8) {
                    print("Received: \(text)")
                    if text.contains("prompt_sent") {
                        DispatchQueue.main.async {
                            self?.startSpin()
                        }
                    }
                }
            }
            if isComplete || error != nil {
                connection.cancel()
                return
            }
            self?.receiveLoop(connection: connection)
        }
    }

    @objc func handleClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp {
            showMenu()
        } else {
            startSpin()
        }
    }

    func showMenu() {
        let menu = NSMenu()

        let headerItem = NSMenuItem(title: "🎰 SlopMachine — Prize Table", action: nil, keyEquivalent: "")
        headerItem.isEnabled = false
        menu.addItem(headerItem)
        menu.addItem(NSMenuItem.separator())

        for prize in prizes {
            let item = NSMenuItem(title: prize.label, action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
        }

        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Spin! (test)", action: #selector(startSpin), keyEquivalent: ""))

        let testMenu = NSMenu()
        for prize in prizes {
            let item = NSMenuItem(title: "Test: \(prize.combo)", action: #selector(testCombo(_:)), keyEquivalent: "")
            item.representedObject = prize.combo
            testMenu.addItem(item)
        }
        let testItem = NSMenuItem(title: "Test Combos", action: nil, keyEquivalent: "")
        testItem.submenu = testMenu
        menu.addItem(testItem)

        menu.addItem(NSMenuItem.separator())
        let demoItem = NSMenuItem(title: "Demo Mode (50% wins)", action: #selector(toggleDemo(_:)), keyEquivalent: "d")
        demoItem.state = demoMode ? .on : .off
        menu.addItem(demoItem)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q"))

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        DispatchQueue.main.async {
            self.statusItem.menu = nil
        }
    }

    @objc func toggleDemo(_ sender: NSMenuItem) {
        demoMode.toggle()
        print("Demo mode: \(demoMode)")
    }

    @objc func testCombo(_ sender: NSMenuItem) {
        guard let combo = sender.representedObject as? String else { return }
        let chars = Array(combo)
        setTitle("[ \(chars[0]) \(chars[1]) \(chars[2]) ]")
        reward(combo: combo)
    }

    @objc func startSpin() {
        spinTimer?.invalidate()
        stopTimer?.invalidate()

        playTickSound()

        spinTimer = Timer.scheduledTimer(withTimeInterval: spinInterval, repeats: true) { [weak self] _ in
            let a = Int.random(in: 0...9)
            let b = Int.random(in: 0...9)
            let c = Int.random(in: 0...9)
            self?.setTitle("[ \(a) \(b) \(c) ]")
        }

        stopTimer = Timer.scheduledTimer(withTimeInterval: spinDuration, repeats: false) { [weak self] _ in
            self?.stopSpin()
        }
    }

    func stopSpin() {
        spinTimer?.invalidate()
        spinTimer = nil

        let roll = Int.random(in: 1...100)
        var cumulative = 0
        var winningCombo: String? = nil

        for pw in prizeWeights {
            let weight = demoMode ? pw.demoWeight : pw.normalWeight
            cumulative += weight
            if roll <= cumulative {
                winningCombo = pw.combo
                break
            }
        }

        if let combo = winningCombo {
            let chars = Array(combo)
            setTitle("[ \(chars[0]) \(chars[1]) \(chars[2]) ]")
            reward(combo: combo)
        } else {
            let a = Int.random(in: 0...9)
            let b = Int.random(in: 0...9)
            let c = Int.random(in: 0...9)
            setTitle("[ \(a) \(b) \(c) ]")
        }
    }

    func reward(combo: String) {
        guard let prize = prizes.first(where: { $0.combo == combo }) else { return }

        let chars = Array(combo)
        setTitle("* \(chars[0]) \(chars[1]) \(chars[2]) *")

        AudioServicesPlaySystemSound(1025)

        for win in popupWindows {
            win.orderOut(nil)
        }
        popupWindows.removeAll()

        switch prize.type {
        case .youtubeShort:
            let shortUrl = youtubeShorts.randomElement()!
            let win = PopupWindow(url: shortUrl, isVideo: true)
            win.orderFront(nil)
            popupWindows.append(win)
        case .gif(let gifUrl):
            let win = PopupWindow(url: gifUrl, autoDismiss: 4)
            win.orderFront(nil)
            popupWindows.append(win)
        case .snake:
            let win = PopupWindow(htmlContent: AppDelegate.snakeHTML)
            popupWindows.append(win)
            NSApp.activate(ignoringOtherApps: true)
            win.makeKeyAndOrderFront(nil)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak win] in
                win?.makeFirstResponder(win?.webView)
            }
        }
    }

    @objc func quit() {
        NSApplication.shared.terminate(nil)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
