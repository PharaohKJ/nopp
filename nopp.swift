import AppKit
import ImageIO

struct Failure: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

let help = """
nopp              曲情報を入力したXの投稿画面を開き、ジャケットをクリップボードにコピー
nopp --check      曲情報と画像を確認（ブラウザと通常のクリップボードは変更しません）
nopp --text       投稿文を標準出力に表示
nopp --no-art     画像なしで投稿画面を開く
nopp --help       このヘルプを表示
"""

func readMusic(withArt: Bool) throws -> (String, Data?) {
    let source = """
    tell application "Music"
        if not running then return {"closed"}
        if player state is not playing then return {"idle"}
        set t to current track
        set songTitle to name of t
        set singer to artist of t
        set albumTitle to album of t
        set cover to missing value
        if \(withArt ? "true" : "false") then
            try
                set cover to raw data of artwork 1 of t
            on error
                try
                    set cover to data of artwork 1 of t
                end try
            end try
        end if
        if player state is not playing or songTitle is not name of current track or singer is not artist of current track or albumTitle is not album of current track then return {"changed"}
        return {"ok", songTitle, singer, albumTitle, cover}
    end tell
    """
    guard let script = NSAppleScript(source: source) else { throw Failure("AppleScriptを初期化できません。") }
    var error: NSDictionary?
    let result = script.executeAndReturnError(&error)
    if let error {
        if (error[NSAppleScript.errorNumber] as? Int) == -1743 {
            throw Failure("システム設定 → プライバシーとセキュリティ → オートメーションで、端末アプリからミュージックへの操作を許可してください。")
        }
        throw Failure("ミュージックから情報を取得できません。\(error[NSAppleScript.errorMessage] ?? error)")
    }
    func field(_ index: Int) -> String {
        guard let item = result.atIndex(index), item.descriptorType != typeType else { return "" }
        return (item.stringValue ?? "").components(separatedBy: .newlines).joined(separator: " ").trimmingCharacters(in: .whitespaces)
    }
    switch field(1) {
    case "closed", "idle": throw Failure("ミュージック.appで曲を再生してください。")
    case "changed": throw Failure("再生状態が変わりました。もう一度実行してください。")
    case "ok": break
    default: throw Failure("ミュージックからの応答を読み取れません。")
    }
    guard !field(2).isEmpty else { throw Failure("曲名を取得できません。") }
    let song = [field(2), field(3)].filter { !$0.isEmpty }.joined(separator: " / ")
    let album = field(4)
    let body = "🎧 #NowPlaying\n\(song)" + (album.isEmpty ? "" : "\n💿 \(album)")
    return (body, result.atIndex(5)?.data)
}

func makePNG(_ data: Data?) throws -> (Data, Int, Int) {
    let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 1024]
    guard let data, let source = CGImageSourceCreateWithData(data as CFData, nil),
          let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
          let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
        throw Failure("ジャケットを取得できません。少し待って再実行するか、画像なしなら nopp --no-art を使ってください。")
    }
    return (png, image.width, image.height)
}

func intent(_ body: String) throws -> URL {
    let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
    guard let encoded = body.addingPercentEncoding(withAllowedCharacters: allowed),
          let url = URL(string: "https://x.com/intent/tweet?text=" + encoded) else {
        throw Failure("投稿用URLを作成できません。")
    }
    return url
}

func run(_ args: [String]) throws {
    let mode = args.first ?? ""
    guard args.count <= 1, ["", "--text", "--check", "--no-art", "-h", "--help"].contains(mode) else {
        throw Failure(help)
    }
    if ["--help", "-h"].contains(mode) { print(help); return }
    let art = mode == "" || mode == "--check"
    let (body, raw) = try readMusic(withArt: art)
    print(body)
    if mode == "--text" { return }
    let url = try intent(body)
    if art {
        let (png, width, height) = try makePNG(raw)
        let check = mode == "--check"
        let board = check ? NSPasteboard.withUniqueName() : NSPasteboard.general
        defer { if check { board.releaseGlobally() } }
        board.clearContents()
        guard board.setData(png, forType: .png) else { throw Failure("画像をコピーできません。") }
        if check {
            guard board.data(forType: .png) == png,
                  URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first?.value == body else {
                throw Failure("画像または投稿文の検証に失敗しました。")
            }
            print("確認OK　PNG \(width)×\(height) / \(png.count) bytes・投稿用URL")
            return
        }
        print("ジャケットをコピーしました。Xの本文欄で ⌘V → 画像を確認 → ⌘Enter")
    }
    guard NSWorkspace.shared.open(url) else { throw Failure("ブラウザを開けませんでした。") }
}

do { try run(Array(CommandLine.arguments.dropFirst())) }
catch {
    FileHandle.standardError.write(Data("nopp: \(error.localizedDescription)\n".utf8))
    exit(1)
}
