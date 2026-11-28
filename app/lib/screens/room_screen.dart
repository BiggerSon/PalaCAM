import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../providers/webrtc_provider.dart';
import 'grid_view_screen.dart';

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key});

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    CamerasScreen(),
    RecordingsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080D18),
      body: SafeArea(child: _screens[_currentIndex]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        backgroundColor: const Color(0xFF121C2C),
        selectedItemColor: const Color(0xFF7774EF),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: 'Ana Sayfa'),
          BottomNavigationBarItem(icon: Icon(Icons.videocam), label: 'Kameralar'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Kayıtlar'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Ayarlar'),
        ],
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WebRTCProvider>();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('PalaCAM', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
                  SizedBox(height: 4),
                  Text('Güvenlik kontrol merkeziniz', style: TextStyle(color: Colors.grey, fontSize: 14)),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const GridViewScreen()));
                    },
                    icon: const Icon(Icons.grid_view_rounded, color: Color(0xFF7774EF), size: 30),
                  ),
                  const SizedBox(width: 4),
                  if (provider.hasPermission("manage_cameras"))
                    IconButton(
                      onPressed: () => _showAddCameraBottomSheet(context),
                      icon: const Icon(Icons.add_circle, color: Color(0xFF7774EF), size: 36),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF121C2C),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(color: Color(0xFF35C991), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    const Text('Sistem Hazır (ONVIF & WSS)', style: TextStyle(color: Color(0xFF35C991), fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('Kameralarınızın bağlantı durumunu buradan takip edebilirsiniz.', style: TextStyle(color: Colors.grey, fontSize: 13)),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(child: _buildStatusBox('Toplam Kamera', '${provider.totalCameras}')),
                    const SizedBox(width: 12),
                    Expanded(child: _buildStatusBox('Bağlı Kamera', '${provider.connectedCameras}', valueColor: const Color(0xFF35C991))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text('Kameralarım', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 12),
          provider.cameras.isEmpty
              ? _buildEmptyState(context)
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: provider.cameras.length,
                  itemBuilder: (context, index) {
                    final cam = provider.cameras[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF121C2C),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: const Color(0xFF080D18), borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.videocam_outlined, color: Color(0xFF7774EF)),
                        ),
                        title: Text(cam.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        subtitle: Text('IP: ${cam.ipAddress}:${cam.port} • ${cam.resolution}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: cam.isConnected ? const Color(0xFF35C991) : Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.arrow_forward_ios, color: Colors.grey, size: 16),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => LiveViewScreen(cameraName: cam.name, cameraId: cam.id)),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildStatusBox(String title, String value, {Color valueColor = Colors.white}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF080D18),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(color: valueColor, fontSize: 22, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(30),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF121C2C),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(Icons.videocam_off, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          const Text('Henüz kamera eklemediniz', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('İlk kameranızı ekleyerek başlayın.', style: TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7774EF),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => _showAddCameraBottomSheet(context),
            icon: const Icon(Icons.add),
            label: const Text('Kamera Ekle'),
          ),
        ],
      ),
    );
  }

  void _showAddCameraBottomSheet(BuildContext context) {
    final nameController = TextEditingController();
    final ipController = TextEditingController();
    final portController = TextEditingController(text: '554');
    final userController = TextEditingController();
    final passController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF121C2C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20, right: 20, top: 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('A2 Kamera Ekle', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Kamera Adı',
                    labelStyle: const TextStyle(color: Colors.grey),
                    filled: true,
                    fillColor: const Color(0xFF080D18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: ipController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'IP Adresi',
                          labelStyle: const TextStyle(color: Colors.grey),
                          filled: true,
                          fillColor: const Color(0xFF080D18),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 1,
                      child: TextField(
                        controller: portController,
                        style: const TextStyle(color: Colors.white),
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Port',
                          labelStyle: const TextStyle(color: Colors.grey),
                          filled: true,
                          fillColor: const Color(0xFF080D18),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: userController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Kullanıcı Adı',
                    labelStyle: const TextStyle(color: Colors.grey),
                    filled: true,
                    fillColor: const Color(0xFF080D18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passController,
                  style: const TextStyle(color: Colors.white),
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Şifre',
                    labelStyle: const TextStyle(color: Colors.grey),
                    filled: true,
                    fillColor: const Color(0xFF080D18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7774EF),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      if (nameController.text.isNotEmpty && ipController.text.isNotEmpty) {
                        context.read<WebRTCProvider>().addCamera(
                          nameController.text,
                          ipController.text,
                          portController.text,
                          userController.text,
                          passController.text,
                          '1080p HD',
                        );
                        Navigator.pop(context);
                      }
                    },
                    child: const Text('Kamerayı Kaydet ve Bağlan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }
}

class CamerasScreen extends StatelessWidget {
  const CamerasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WebRTCProvider>();
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Kamera Yönetimi', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7774EF)),
                onPressed: () => provider.scanOnvifDevices(),
                icon: const Icon(Icons.radar, color: Colors.white),
                label: const Text('ONVIF Tara', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (provider.isScanningOnvif)
            const Center(child: CircularProgressIndicator(color: Color(0xFF7774EF)))
          else if (provider.discoveredOnvifDevices.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFF121C2C), borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Bulunan ONVIF Cihazlar', style: TextStyle(color: Color(0xFF35C991), fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ...provider.discoveredOnvifDevices.map((dev) => ListTile(
                    title: Text(dev.name, style: const TextStyle(color: Colors.white)),
                    subtitle: Text('IP: ${dev.ipAddress}', style: const TextStyle(color: Colors.grey)),
                    trailing: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF35C991)),
                      onPressed: () {
                        provider.addCamera(dev.name, dev.ipAddress, dev.port, "admin", "", "1080p HD");
                      },
                      child: const Text('Ekle', style: TextStyle(color: Colors.white)),
                    ),
                  )),
                ],
              ),
            ),
          Expanded(
            child: provider.cameras.isEmpty
                ? const Center(child: Text('Kamera bulunamadı', style: TextStyle(color: Colors.grey)))
                : ListView.builder(
                    itemCount: provider.cameras.length,
                    itemBuilder: (context, index) {
                      final cam = provider.cameras[index];
                      return Card(
                        color: const Color(0xFF121C2C),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        child: ListTile(
                          title: Text(cam.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          subtitle: Text('IP: ${cam.ipAddress}:${cam.port}', style: const TextStyle(color: Colors.grey)),
                          trailing: provider.hasPermission("manage_cameras")
                              ? IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                  onPressed: () => provider.removeCamera(cam.id),
                                )
                              : const Text('Yetkisiz', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        ),
                      );
                    },
                  ),
          )
        ],
      ),
    );
  }
}

class RecordingsScreen extends StatelessWidget {
  const RecordingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text('Kayıt Geçmişi Bulunmuyor', style: TextStyle(color: Colors.grey, fontSize: 16)),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WebRTCProvider>();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Ayarlar & Güvenlik', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 20),
        SwitchListTile(
          title: const Text('Hareket Algılama ve Alarm Bildirimleri', style: TextStyle(color: Colors.white)),
          subtitle: const Text('Anlık push bildirimlerini etkinleştir', style: TextStyle(color: Colors.grey, fontSize: 12)),
          value: provider.motionDetectionEnabled,
          activeThumbColor: const Color(0xFF7774EF),
          onChanged: (val) => provider.toggleMotionDetection(),
        ),
        const Divider(color: Colors.grey),
        SwitchListTile(
          title: const Text('Zamanlanmış Kayıt Modu', style: TextStyle(color: Colors.white)),
          subtitle: Text('Aktif Aralık: ${provider.scheduleStart} - ${provider.scheduleEnd}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
          value: provider.scheduleRecordingEnabled,
          activeThumbColor: const Color(0xFF7774EF),
          onChanged: (val) => provider.toggleScheduleRecording(val, "22:00", "06:00"),
        ),
        const Divider(color: Colors.grey),
        const SizedBox(height: 10),
        const Text('Kullanıcı Yetki Matrisi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: provider.userRole,
          dropdownColor: const Color(0xFF121C2C),
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFF121C2C),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
          items: const [
            DropdownMenuItem(value: 'admin', child: Text('Admin (Tam Yetki / Yönetim)')),
            DropdownMenuItem(value: 'operator', child: Text('Operatör (PTZ & İzleme)')),
            DropdownMenuItem(value: 'viewer', child: Text('İzleyici (Sadece Canlı Yayın)')),
          ],
          onChanged: (val) {
            if (val != null) provider.setUserRole(val);
          },
        ),
      ],
    );
  }
}

class LiveViewScreen extends StatefulWidget {
  final String cameraName;
  final String cameraId;
  const LiveViewScreen({super.key, required this.cameraName, required this.cameraId});

  @override
  State<LiveViewScreen> createState() => _LiveViewScreenState();
}

class _LiveViewScreenState extends State<LiveViewScreen> {
  double _currentZoom = 1.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WebRTCProvider>().connectAndWatch();
    });
  }

  @override
  void dispose() {
    context.read<WebRTCProvider>().disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WebRTCProvider>();
    final camera = provider.cameras.firstWhere(
      (c) => c.id == widget.cameraId,
      orElse: () => CameraModel(id: '', name: widget.cameraName, ipAddress: '', port: '', username: '', password: '', isConnected: false, resolution: '', streamId: ''),
    );

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(widget.cameraName, style: const TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: Text(
              camera.isSubStreamActive ? 'SUB' : 'MAIN',
              style: TextStyle(
                color: camera.isSubStreamActive ? const Color(0xFF35C991) : Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            onPressed: () => provider.toggleDualStream(widget.cameraId),
          ),
          if (provider.hasPermission("reboot"))
            IconButton(
              icon: const Icon(Icons.restart_alt, color: Colors.orangeAccent),
              onPressed: () => provider.rebootCamera(widget.cameraId),
              tooltip: 'Kamerayı Yeniden Başlat',
            ),
        ],
      ),
      body: SafeArea(
        child: SizedBox.expand(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (provider.status == ConnectionStatus.connected)
                InteractiveViewer(
                  minScale: 1.0,
                  maxScale: 5.0,
                  onInteractionUpdate: (details) {
                    setState(() {
                      _currentZoom = details.scale;
                    });
                    if (_currentZoom != 1.0 && provider.hasPermission("ptz")) {
                      provider.sendPtzCommand('zoom', zoomLevel: _currentZoom);
                    }
                  },
                  child: RTCVideoView(
                    provider.remoteRenderer,
                    objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                  ),
                )
              else
                Container(
                  color: Colors.black,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (provider.status == ConnectionStatus.connecting)
                          const CircularProgressIndicator(color: Color(0xFF7774EF)),
                        const SizedBox(height: 16),
                        Text(
                          provider.statusMessage,
                          style: const TextStyle(color: Colors.white, fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              if (provider.hasPermission("ptz"))
                Positioned(
                  top: 20,
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF121C2C).withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('PTZ Kontrol', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        IconButton(
                          icon: const Icon(Icons.keyboard_arrow_up, color: Colors.white),
                          onPressed: () => provider.sendPtzCommand('up'),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.keyboard_arrow_left, color: Colors.white),
                              onPressed: () => provider.sendPtzCommand('left'),
                            ),
                            const SizedBox(width: 24),
                            IconButton(
                              icon: const Icon(Icons.keyboard_arrow_right, color: Colors.white),
                              onPressed: () => provider.sendPtzCommand('right'),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white),
                          onPressed: () => provider.sendPtzCommand('down'),
                        ),
                        const Divider(color: Colors.grey, height: 16),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7774EF), padding: const EdgeInsets.symmetric(horizontal: 8)),
                              onPressed: () => provider.sendPtzCommand('preset-1', presetId: 1),
                              child: const Text('P1', style: TextStyle(color: Colors.white, fontSize: 11)),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7774EF), padding: const EdgeInsets.symmetric(horizontal: 8)),
                              onPressed: () => provider.sendPtzCommand('preset-2', presetId: 2),
                              child: const Text('P2', style: TextStyle(color: Colors.white, fontSize: 11)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        TextButton.icon(
                          style: TextButton.styleFrom(foregroundColor: const Color(0xFF35C991)),
                          onPressed: () => provider.sendPtzCommand('patrol-start'),
                          icon: const Icon(Icons.autorenew, size: 14),
                          label: const Text('Tur Başlat', style: TextStyle(fontSize: 11)),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                bottom: 30,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (provider.hasPermission("audio"))
                      IconButton(
                        icon: Icon(
                          provider.isMicActive ? Icons.mic : Icons.mic_off,
                          color: provider.isMicActive ? const Color(0xFF35C991) : Colors.white,
                        ),
                        onPressed: () => provider.toggleTwoWayAudio(),
                      ),
                    if (provider.hasPermission("audio")) const SizedBox(width: 20),
                    IconButton(
                      icon: const Icon(Icons.camera_alt, color: Colors.white),
                      onPressed: () => provider.takeSnapshot(),
                    ),
                    const SizedBox(width: 20),
                    IconButton(
                      icon: Icon(
                        Icons.fiber_manual_record,
                        color: provider.isRecording ? Colors.amber : Colors.red,
                      ),
                      onPressed: () => provider.toggleLocalRecording(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}