import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/webrtc_provider.dart';

class GridViewScreen extends StatefulWidget {
  const GridViewScreen({super.key});

  @override
  State<GridViewScreen> createState() => _GridViewScreenState();
}

class _GridViewScreenState extends State<GridViewScreen> {
  int _gridColumnCount = 2; // Varsayılan 2x2 görünüm

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WebRTCProvider>();
    final cameras = provider.cameras;

    return Scaffold(
      backgroundColor: const Color(0xFF080D18),
      appBar: AppBar(
        backgroundColor: const Color(0xFF121C2C),
        title: const Text('Çoklu Kamera Matrisi', style: TextStyle(color: Colors.white, fontSize: 18)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          // Grid sütun sayısını değiştirme (2x2 veya 3x3)
          IconButton(
            icon: Icon(_gridColumnCount == 2 ? Icons.grid_view : Icons.apps, color: const Color(0xFF7774EF)),
            onPressed: () {
              setState(() {
                _gridColumnCount = _gridColumnCount == 2 ? 3 : 2;
              });
            },
            tooltip: 'Görünüm Düzenini Değiştir',
          ),
        ],
      ),
      body: cameras.isEmpty
          ? const Center(
              child: Text(
                'Görüntülenecek kamera bulunamadı.',
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(10.0),
              child: GridView.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _gridColumnCount,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 16 / 11,
                ),
                itemCount: cameras.length,
                itemBuilder: (context, index) {
                  final cam = cameras[index];
                  return Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF121C2C),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: cam.isConnected ? const Color(0xFF35C991).withOpacity(0.5) : Colors.red.withOpacity(0.5),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Kamera Başlık Çubuğu
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: const BoxDecoration(
                            color: Color(0xFF080D18),
                            borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  cam.name,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: cam.isConnected ? const Color(0xFF35C991) : Colors.red,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Kamera Görüntü Alanı (Simüle edilmiş veya WebRTC Render)
                        Expanded(
                          child: Container(
                            alignment: Alignment.center,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Center(
                                  child: Icon(
                                    Icons.videocam,
                                    size: 36,
                                    color: Colors.grey.withOpacity(0.4),
                                  ),
                                ),
                                Center(
                                  child: Text(
                                    cam.resolution,
                                    style: TextStyle(color: Colors.grey.withOpacity(0.7), fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}