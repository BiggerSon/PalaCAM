import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config.dart';

enum ConnectionStatus { disconnected, connecting, connected, error }

class CameraModel {
  final String id;
  final String name;
  final String ipAddress;
  final String port;
  final String username;
  final String password;
  bool isConnected;
  final String resolution;
  final String streamId;
  bool isSubStreamActive;

  CameraModel({
    required this.id,
    required this.name,
    required this.ipAddress,
    required this.port,
    required this.username,
    required this.password,
    required this.isConnected,
    required this.resolution,
    required this.streamId,
    this.isSubStreamActive = false,
  });
}

class OnvifDevice {
  final String name;
  final String ipAddress;
  final String port;

  OnvifDevice({
    required this.name,
    required this.ipAddress,
    required this.port,
  });
}

class WebRTCProvider extends ChangeNotifier {
  WebSocketChannel? _channel;
  RTCPeerConnection? _pc;
  MediaStream? _remoteStream;
  MediaStream? _localAudioStream;
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();

  ConnectionStatus status = ConnectionStatus.disconnected;
  String statusMessage = "Bağlantı bekleniyor";

  bool isMicActive = false;
  bool isRecording = false;
  bool motionDetectionEnabled = true;
  String userRole = "admin";

  bool scheduleRecordingEnabled = false;
  String scheduleStart = "22:00";
  String scheduleEnd = "06:00";

  bool isScanningOnvif = false;
  final List<OnvifDevice> discoveredOnvifDevices = [];

  final Map<String, dynamic> _pending = {};
  int _reqCounter = 0;
  bool _rendererInitialized = false;

  final List<CameraModel> _cameras = [];

  List<CameraModel> get cameras => _cameras;
  int get totalCameras => _cameras.length;
  int get connectedCameras => _cameras.where((c) => c.isConnected).length;

  bool hasPermission(String action) {
    if (userRole == "admin") return true;
    if (userRole == "operator") {
      return action == "ptz" || action == "view" || action == "audio" || action == "reboot";
    }
    if (userRole == "viewer") {
      return action == "view";
    }
    return false;
  }

  void addCamera(
    String name,
    String ipAddress,
    String port,
    String username,
    String password,
    String resolution,
  ) {
    if (!hasPermission("manage_cameras")) return;
    final newCam = CameraModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      ipAddress: ipAddress,
      port: port.isEmpty ? '554' : port,
      username: username,
      password: password,
      isConnected: true,
      resolution: resolution,
      streamId: 'stream-${DateTime.now().millisecondsSinceEpoch}',
    );
    _cameras.add(newCam);
    notifyListeners();
  }

  void removeCamera(String id) {
    if (!hasPermission("manage_cameras")) return;
    _cameras.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  Future<void> scanOnvifDevices() async {
    if (_channel == null || status != ConnectionStatus.connected) return;
    isScanningOnvif = true;
    discoveredOnvifDevices.clear();
    notifyListeners();

    try {
      final response = await _request("onvif-discover", {});
      final List devices = response["data"]["devices"] ?? [];
      for (final dev in devices) {
        discoveredOnvifDevices.add(
          OnvifDevice(
            name: dev["name"] ?? "A2 Kamera",
            ipAddress: dev["ipAddress"] ?? "",
            port: dev["port"] ?? "554",
          ),
        );
      }
    } catch (e) {
      debugPrint("ONVIF tarama hatası: $e");
    }

    isScanningOnvif = false;
    notifyListeners();
  }

  void rebootCamera(String cameraId) {
    if (!hasPermission("reboot")) return;
    if (_channel != null && status == ConnectionStatus.connected) {
      _channel!.sink.add(jsonEncode({
        "type": "reboot-camera",
        "data": {"cameraId": cameraId}
      }));
    }
  }

  void toggleScheduleRecording(bool val, String start, String end) {
    scheduleRecordingEnabled = val;
    scheduleStart = start;
    scheduleEnd = end;
    notifyListeners();
  }

  void toggleDualStream(String cameraId) {
    final index = _cameras.indexWhere((c) => c.id == cameraId);
    if (index != -1) {
      _cameras[index].isSubStreamActive = !_cameras[index].isSubStreamActive;
      notifyListeners();
      if (_channel != null && status == ConnectionStatus.connected) {
        _channel!.sink.add(jsonEncode({
          "type": "set-stream-profile",
          "data": {
            "cameraId": cameraId,
            "subStream": _cameras[index].isSubStreamActive,
          }
        }));
      }
    }
  }

  void toggleMotionDetection() {
    motionDetectionEnabled = !motionDetectionEnabled;
    notifyListeners();
    if (_channel != null && status == ConnectionStatus.connected) {
      _channel!.sink.add(jsonEncode({
        "type": "set-motion-detection",
        "data": {"enabled": motionDetectionEnabled}
      }));
    }
  }

  void setUserRole(String role) {
    userRole = role;
    notifyListeners();
  }

  Future<void> _ensureRenderer() async {
    if (!_rendererInitialized) {
      await remoteRenderer.initialize();
      _rendererInitialized = true;
    }
  }

  String _nextRequestId() {
    _reqCounter++;
    return "req-$_reqCounter";
  }

  Future<dynamic> _request(String type, Map data) async {
    if (_channel == null) throw Exception("WebSocket bağlantısı aktif değil.");
    final requestId = _nextRequestId();
    final completer = Completer();
    _pending[requestId] = completer;

    final payload = jsonEncode({
      "type": type,
      "requestId": requestId,
      "data": data,
    });

    _channel!.sink.add(payload);

    return completer.future.timeout(const Duration(seconds: 15), onTimeout: () {
      _pending.remove(requestId);
      throw TimeoutException("Sunucudan yanıt alınamadı: $type");
    });
  }

  void _handleIncoming(dynamic raw) {
    Map msg;
    try {
      msg = jsonDecode(raw as String) as Map;
    } catch (e) {
      return;
    }

    final String type = msg["type"] ?? "";
    final String? requestId = msg["requestId"];

    if (requestId != null && _pending.containsKey(requestId)) {
      final completer = _pending.remove(requestId);
      if (completer != null && !completer.isCompleted) {
        if (type == "error") {
          completer.completeError(Exception(msg["data"]?["message"] ?? "sunucu hatası"));
        } else {
          completer.complete(msg);
        }
      }
    }

    if (type == "motion-alert") {
      debugPrint("GERÇEK ZAMANLI ALARM: ${msg["data"]?["message"]}");
    }
  }

  void sendPtzCommand(String action, {int? presetId, double? zoomLevel}) {
    if (!hasPermission("ptz")) return;
    if (_channel != null && status == ConnectionStatus.connected) {
      final payload = jsonEncode({
        "type": "ptz-control",
        "data": {
          "action": action,
          "presetId": presetId,
          "zoomLevel": zoomLevel,
        }
      });
      _channel!.sink.add(payload);
    }
  }

  Future<void> toggleTwoWayAudio() async {
    if (!hasPermission("audio")) return;
    if (_pc == null) return;
    if (isMicActive) {
      if (_localAudioStream != null) {
        for (var track in _localAudioStream!.getTracks()) {
          track.stop();
        }
        _localAudioStream = null;
      }
      isMicActive = false;
      notifyListeners();
    } else {
      try {
        final Map<String, dynamic> mediaConstraints = {
          'audio': true,
          'video': false,
        };
        _localAudioStream = await navigator.mediaDevices.getUserMedia(mediaConstraints);
        for (var track in _localAudioStream!.getTracks()) {
          await _pc!.addTrack(track, _localAudioStream!);
        }
        isMicActive = true;
        notifyListeners();
      } catch (e) {
        debugPrint("Mikrofon hatası: $e");
      }
    }
  }

  void toggleLocalRecording() {
    isRecording = !isRecording;
    notifyListeners();
    if (_channel != null && status == ConnectionStatus.connected) {
      _channel!.sink.add(jsonEncode({
        "type": "server-record",
        "data": {"recording": isRecording}
      }));
    }
  }

  Future<void> takeSnapshot() async {
    if (_remoteStream != null && _channel != null) {
      _channel!.sink.add(jsonEncode({
        "type": "take-snapshot",
        "data": {}
      }));
    }
  }

  Future<void> connectAndWatch() async {
    await _ensureRenderer();

    status = ConnectionStatus.connecting;
    statusMessage = "VPS sunucusuna güvenli bağlanılıyor (WSS)";
    notifyListeners();

    try {
      final secureUrl = AppConfig.serverUrl.startsWith("ws://") 
          ? AppConfig.serverUrl.replaceFirst("ws://", "wss://") 
          : AppConfig.serverUrl;

      _channel = WebSocketChannel.connect(Uri.parse(secureUrl));
      _channel!.stream.listen(
        _handleIncoming,
        onError: (err) {
          status = ConnectionStatus.error;
          statusMessage = "Bağlantı hatası: $err";
          notifyListeners();
        },
        onDone: () {
          status = ConnectionStatus.disconnected;
          statusMessage = "Sunucu bağlantısı kapandı";
          notifyListeners();
        },
      );

      final registerResp = await _request("register", {"role": userRole});
      final routerRtpCapabilities = registerResp["data"]["routerRtpCapabilities"];

      final transportResp = await _request("create-transport", {});
      final tData = transportResp["data"];
      final String transportId = tData["id"];
      final iceParameters = tData["iceParameters"];
      final List iceCandidates = tData["iceCandidates"];
      final dtlsParameters = tData["dtlsParameters"];

      final producersResp = await _request("get-producers", {});
      final List producers = producersResp["data"]["producers"];

      final videoProducer = producers.firstWhere(
        (p) => p["kind"] == "video",
        orElse: () => null,
      );

      if (videoProducer == null) {
        statusMessage = "Sunucuda aktif kamera yayını yok";
        status = ConnectionStatus.error;
        notifyListeners();
        return;
      }

      final consumeResp = await _request("consume", {
        "transportId": transportId,
        "producerId": videoProducer["producerId"],
        "rtpCapabilities": routerRtpCapabilities,
      });

      final consumeData = consumeResp["data"];
      final rtpParameters = consumeData["rtpParameters"];

      await _setupPeerConnection(
        iceParameters: iceParameters,
        iceCandidates: iceCandidates,
        dtlsParameters: dtlsParameters,
        rtpParameters: rtpParameters,
        transportId: transportId,
      );

      status = ConnectionStatus.connected;
      statusMessage = "Canlı yayına bağlandı";
      notifyListeners();
    } catch (e) {
      status = ConnectionStatus.error;
      statusMessage = "Bağlantı Hatası: $e";
      notifyListeners();
    }
  }

  Future<void> _setupPeerConnection({
    required Map iceParameters,
    required List iceCandidates,
    required Map dtlsParameters,
    required Map rtpParameters,
    required String transportId,
  }) async {
    final config = {
      "iceServers": [
        {"urls": "stun:stun.l.google.com:19302"}
      ],
      "sdpSemantics": "unified-plan",
    };

    _pc = await createPeerConnection(config);

    _pc!.onTrack = (RTCTrackEvent event) {
      if (event.track.kind == "video" && event.streams.isNotEmpty) {
        _remoteStream = event.streams[0];
        remoteRenderer.srcObject = _remoteStream;
        notifyListeners();
      }
    };

    final offerSdp = _buildRemoteOfferSdp(
      iceParameters: iceParameters,
      iceCandidates: iceCandidates,
      dtlsParameters: dtlsParameters,
      rtpParameters: rtpParameters,
    );

    await _pc!.setRemoteDescription(RTCSessionDescription(offerSdp, "offer"));

    final answer = await _pc!.createAnswer();
    await _pc!.setLocalDescription(answer);

    final localFingerprint = _extractFingerprint(answer.sdp ?? "");

    await _request("connect-transport", {
      "transportId": transportId,
      "dtlsParameters": {
        "fingerprints": [
          {"algorithm": "sha-256", "value": localFingerprint}
        ],
        "role": "client",
      },
    });
  }

  String _extractFingerprint(String sdp) {
    final lines = sdp.split("\n");
    for (final line in lines) {
      if (line.startsWith("a=fingerprint:")) {
        final parts = line.trim().split(" ");
        if (parts.length >= 2) return parts[1];
      }
    }
    return "";
  }

  String _buildRemoteOfferSdp({
    required Map iceParameters,
    required List iceCandidates,
    required Map dtlsParameters,
    required Map rtpParameters,
  }) {
    final String ufrag = iceParameters["usernameFragment"];
    final String pwd = iceParameters["password"];
    final List fingerprints = dtlsParameters["fingerprints"];
    final fp = fingerprints.firstWhere((f) => f["algorithm"] == "sha-256", orElse: () => fingerprints.first);

    final List codecs = rtpParameters["codecs"];
    final codec = codecs.first;
    final int payloadType = codec["payloadType"];
    final String codecName = (codec["mimeType"] as String).split("/").last;
    final int clockRate = codec["clockRate"];

    final List encodings = rtpParameters["encodings"];
    final int ssrc = encodings.first["ssrc"] is int ? encodings.first["ssrc"] : Random().nextInt(0xFFFFFFF);

    final candidateLines = StringBuffer();
    int foundation = 1;
    for (final cand in iceCandidates) {
      final String ip = cand["ip"];
      final int port = cand["port"];
      final String protocol = cand["protocol"];
      final int priority = cand["priority"] ?? 1;
      candidateLines.writeln("a=candidate:$foundation 1 $protocol $priority $ip $port typ host");
      foundation++;
    }

    final sdp = StringBuffer();
    sdp.writeln("v=0");
    sdp.writeln("o=- 0 0 IN IP4 127.0.0.1");
    sdp.writeln("s=PalaCAM");
    sdp.writeln("t=0 0");
    sdp.writeln("a=group:BUNDLE 0");
    sdp.writeln("a=msid-semantic: WMS palacam-stream");
    sdp.writeln("m=video 9 UDP/TLS/RTP/SAVPF $payloadType");
    sdp.writeln("c=IN IP4 0.0.0.0");
    sdp.writeln("a=rtcp:9 IN IP4 0.0.0.0");
    sdp.write(candidateLines.toString());
    sdp.writeln("a=ice-ufrag:$ufrag");
    sdp.writeln("a=ice-pwd:$pwd");
    sdp.writeln("a=ice-options:trickle");
    sdp.writeln("a=fingerprint:${fp["algorithm"]} ${fp["value"]}");
    sdp.writeln("a=setup:actpass");
    sdp.writeln("a=mid:0");
    sdp.writeln("a=sendonly");
    sdp.writeln("a=rtcp-mux");
    sdp.writeln("a=rtpmap:$payloadType $codecName/$clockRate");
    sdp.writeln("a=ssrc:$ssrc cname:palacam-camera");
    sdp.writeln("a=ssrc:$ssrc msid:palacam-stream palacam-video");

    return sdp.toString();
  }

  Future<void> disconnect() async {
    if (_localAudioStream != null) {
      for (var track in _localAudioStream!.getTracks()) {
        track.stop();
      }
      _localAudioStream = null;
    }
    await _pc?.close();
    _pc = null;
    await _channel?.sink.close();
    _channel = null;
    remoteRenderer.srcObject = null;
    status = ConnectionStatus.disconnected;
    statusMessage = "Bağlantı kapatıldı";
    notifyListeners();
  }

  @override
  void dispose() {
    disconnect();
    remoteRenderer.dispose();
    super.dispose();
  }
}