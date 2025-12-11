import Flutter
import UIKit
import AVFoundation
import AVKit

public class HybridVideoPlayerPlugin: NSObject, FlutterPlugin {
    private var channel: FlutterMethodChannel?
    private var players: [Int: AVPlayer] = [:]
    private var playerObservers: [Int: [NSKeyValueObservation]] = [:]
    private var timeObservers: [Int: Any] = [:]
    
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "hybrid_video_player", binaryMessenger: registrar.messenger())
        let instance = HybridVideoPlayerPlugin()
        instance.channel = channel
        registrar.addMethodCallDelegate(instance, channel: channel)
        
        // Register platform view factory
        let factory = HybridVideoPlayerViewFactory(messenger: registrar.messenger(), players: instance.players)
        registrar.register(factory, withId: "hybrid_video_player_view")
    }
    
    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "create":
            guard let args = call.arguments as? [String: Any],
                  let dataSource = args["dataSource"] as? String else {
                result(FlutterError(code: "INVALID_ARGUMENT", message: "Invalid arguments", details: nil))
                return
            }
            
            let autoPlay = args["autoPlay"] as? Bool ?? false
            let looping = args["looping"] as? Bool ?? false
            let volume = Float(args["volume"] as? Double ?? 1.0)
            let playbackSpeed = Float(args["playbackSpeed"] as? Double ?? 1.0)
            
            let url: URL
            if dataSource.hasPrefix("http://") || dataSource.hasPrefix("https://") {
                url = URL(string: dataSource)!
            } else {
                url = URL(fileURLWithPath: dataSource)
            }
            
            let playerItem = AVPlayerItem(url: url)
            let player = AVPlayer(playerItem: playerItem)
            player.volume = volume
            player.rate = playbackSpeed
            
            let playerId = players.count
            players[playerId] = player
            
            // Set up observers
            setupPlayerObservers(playerId: playerId, player: player, looping: looping)
            
            if autoPlay {
                player.play()
            }
            
            result(playerId)
            
        case "initialize":
            guard let args = call.arguments as? [String: Any],
                  let playerId = args["playerId"] as? Int,
                  players[playerId] != nil else {
                result(FlutterError(code: "PLAYER_NOT_FOUND", message: "Player not found", details: nil))
                return
            }
            result(nil)
            
        case "play":
            guard let args = call.arguments as? [String: Any],
                  let playerId = args["playerId"] as? Int,
                  let player = players[playerId] else {
                result(FlutterError(code: "PLAYER_NOT_FOUND", message: "Player not found", details: nil))
                return
            }
            player.play()
            result(nil)
            
        case "pause":
            guard let args = call.arguments as? [String: Any],
                  let playerId = args["playerId"] as? Int,
                  let player = players[playerId] else {
                result(FlutterError(code: "PLAYER_NOT_FOUND", message: "Player not found", details: nil))
                return
            }
            player.pause()
            result(nil)
            
        case "seekTo":
            guard let args = call.arguments as? [String: Any],
                  let playerId = args["playerId"] as? Int,
                  let position = args["position"] as? Int,
                  let player = players[playerId] else {
                result(FlutterError(code: "PLAYER_NOT_FOUND", message: "Player not found", details: nil))
                return
            }
            let time = CMTimeMake(value: Int64(position), timescale: 1000)
            player.seek(to: time)
            result(nil)
            
        case "setVolume":
            guard let args = call.arguments as? [String: Any],
                  let playerId = args["playerId"] as? Int,
                  let volume = args["volume"] as? Double,
                  let player = players[playerId] else {
                result(FlutterError(code: "PLAYER_NOT_FOUND", message: "Player not found", details: nil))
                return
            }
            player.volume = Float(volume)
            result(nil)
            
        case "setPlaybackSpeed":
            guard let args = call.arguments as? [String: Any],
                  let playerId = args["playerId"] as? Int,
                  let speed = args["speed"] as? Double,
                  let player = players[playerId] else {
                result(FlutterError(code: "PLAYER_NOT_FOUND", message: "Player not found", details: nil))
                return
            }
            player.rate = Float(speed)
            result(nil)
            
        case "dispose":
            guard let args = call.arguments as? [String: Any],
                  let playerId = args["playerId"] as? Int else {
                result(FlutterError(code: "INVALID_ARGUMENT", message: "Invalid player ID", details: nil))
                return
            }
            disposePlayer(playerId: playerId)
            result(nil)
            
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    private func setupPlayerObservers(playerId: Int, player: AVPlayer, looping: Bool) {
        var observers: [NSKeyValueObservation] = []
        
        // Observe player item status
        let statusObserver = player.currentItem?.observe(\.status, options: [.new]) { [weak self] item, _ in
            if item.status == .readyToPlay {
                let duration = item.duration.seconds * 1000
                self?.sendEvent(playerId: playerId, event: "initialized", value: ["duration": Int(duration)])
            } else if item.status == .failed {
                self?.sendEvent(playerId: playerId, event: "error", value: item.error?.localizedDescription ?? "Unknown error")
            }
        }
        if let observer = statusObserver {
            observers.append(observer)
        }
        
        // Observe playback buffer
        let bufferObserver = player.currentItem?.observe(\.isPlaybackBufferEmpty, options: [.new]) { [weak self] item, _ in
            if item.isPlaybackBufferEmpty {
                self?.sendEvent(playerId: playerId, event: "bufferingStart", value: nil)
            } else {
                self?.sendEvent(playerId: playerId, event: "bufferingEnd", value: nil)
            }
        }
        if let observer = bufferObserver {
            observers.append(observer)
        }
        
        // Observe playback rate (playing/paused)
        let rateObserver = player.observe(\.rate, options: [.new]) { [weak self] player, _ in
            if player.rate > 0 {
                self?.sendEvent(playerId: playerId, event: "playing", value: nil)
            } else {
                self?.sendEvent(playerId: playerId, event: "paused", value: nil)
            }
        }
        observers.append(rateObserver)
        
        // Set up looping
        if looping {
            NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime,
                object: player.currentItem,
                queue: .main
            ) { [weak self] _ in
                player.seek(to: .zero)
                player.play()
            }
        } else {
            NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime,
                object: player.currentItem,
                queue: .main
            ) { [weak self] _ in
                self?.sendEvent(playerId: playerId, event: "completed", value: nil)
            }
        }
        
        // Time observer for position updates
        let interval = CMTimeMake(value: 1, timescale: 2) // Update every 500ms
        let timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            let position = Int(time.seconds * 1000)
            self?.sendEvent(playerId: playerId, event: "position", value: position)
        }
        timeObservers[playerId] = timeObserver
        
        playerObservers[playerId] = observers
    }
    
    private func disposePlayer(playerId: Int) {
        if let timeObserver = timeObservers[playerId] {
            players[playerId]?.removeTimeObserver(timeObserver)
            timeObservers.removeValue(forKey: playerId)
        }
        
        playerObservers[playerId]?.forEach { $0.invalidate() }
        playerObservers.removeValue(forKey: playerId)
        
        players[playerId]?.pause()
        players.removeValue(forKey: playerId)
    }
    
    private func sendEvent(playerId: Int, event: String, value: Any?) {
        let eventMap: [String: Any] = [
            "playerId": playerId,
            "event": [
                "event": event,
                "value": value ?? NSNull()
            ]
        ]
        channel?.invokeMethod("onEvent", arguments: eventMap)
    }
}

class HybridVideoPlayerViewFactory: NSObject, FlutterPlatformViewFactory {
    private var messenger: FlutterBinaryMessenger
    private var players: [Int: AVPlayer]
    
    init(messenger: FlutterBinaryMessenger, players: [Int: AVPlayer]) {
        self.messenger = messenger
        self.players = players
        super.init()
    }
    
    func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
        let argsDict = args as? [String: Any]
        let playerId = argsDict?["playerId"] as? Int ?? -1
        let player = players[playerId]
        return HybridVideoPlayerView(frame: frame, viewId: viewId, player: player)
    }
    
    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
        return FlutterStandardMessageCodec.sharedInstance()
    }
}

class HybridVideoPlayerView: NSObject, FlutterPlatformView {
    private var playerViewController: AVPlayerViewController
    private var player: AVPlayer?
    
    init(frame: CGRect, viewId: Int64, player: AVPlayer?) {
        self.player = player
        self.playerViewController = AVPlayerViewController()
        self.playerViewController.player = player
        self.playerViewController.showsPlaybackControls = false
        super.init()
    }
    
    func view() -> UIView {
        return playerViewController.view
    }
}
