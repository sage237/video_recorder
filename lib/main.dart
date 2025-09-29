import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:network_info_plus/network_info_plus.dart'; // New import

// --- (Keep main and MyApp classes as they are) ---

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cameras = await availableCameras();
  runApp(MyApp(cameras: cameras));
}

class MyApp extends StatelessWidget {
  final List<CameraDescription> cameras;
  const MyApp({super.key, required this.cameras});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Video Recorder App',
      theme: ThemeData(
        primarySwatch: Colors.blueGrey,
        // Use a modern, dark theme for a better camera experience
        brightness: Brightness.dark,
      ),
      home: VideoRecorderScreen(cameras: cameras),
    );
  }
}

// --------------------------------------------------

class VideoRecorderScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  const VideoRecorderScreen({super.key, required this.cameras});

  @override
  State<VideoRecorderScreen> createState() => _VideoRecorderScreenState();
}

// class _VideoRecorderScreenState extends State<VideoRecorderScreen> {
//   CameraController? _controller;
//   late Future<void> _initializeControllerFuture;
//   String _referenceNumber = '';
//   bool _isRecording = false;
//   String _statusMessage = 'Ready to record';
//
//   @override
//   void initState() {
//     super.initState();
//     _initializeCamera();
//   }
//
//   void _initializeCamera() {
//     if (widget.cameras.isEmpty) {
//       _statusMessage = 'No cameras available';
//       return;
//     }
//     // Prioritize a back camera if available, otherwise use the first one.
//     final backCamera = widget.cameras.firstWhere(
//             (camera) => camera.lensDirection == CameraLensDirection.back,
//         orElse: () => widget.cameras.first);
//
//     _controller = CameraController(
//       backCamera,
//       ResolutionPreset.high, // Increased resolution for better quality
//       enableAudio: true,
//     );
//     _initializeControllerFuture = _controller!.initialize().catchError((e) {
//       _showSnackBar('Camera initialization failed: $e');
//     });
//   }
//
//   @override
//   void dispose() {
//     _controller?.dispose();
//     super.dispose();
//   }
//
//   Future<void> _startRecording() async {
//     try {
//       await _initializeControllerFuture;
//       if (!_controller!.value.isInitialized) {
//         _showSnackBar('Camera not initialized');
//         return;
//       }
//
//       await _controller!.startVideoRecording();
//       setState(() {
//         _isRecording = true;
//         _statusMessage = 'Recording...';
//       });
//     } catch (e) {
//       _showSnackBar('Error starting recording: $e');
//     }
//   }
//
//   Future<void> _stopRecording() async {
//     if (!_controller!.value.isRecordingVideo) {
//       return;
//     }
//
//     try {
//       final videoFile = await _controller!.stopVideoRecording();
//       setState(() {
//         _isRecording = false;
//         _statusMessage = 'Stopping...';
//       });
//
//       // Show dialog to get reference number before saving
//       await _promptForReferenceNumber(videoFile);
//     } catch (e) {
//       _showSnackBar('Error stopping recording: $e');
//     }
//   }
//
//   Future<void> _promptForReferenceNumber(XFile videoFile) async {
//     String tempReferenceNumber = '';
//     await showDialog<void>(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext context) {
//         return AlertDialog(
//           title: const Text('Enter Reference Number'),
//           content: TextField(
//             autofocus: true,
//             decoration: const InputDecoration(
//               hintText: 'e.g., Incident-2024-001',
//               border: OutlineInputBorder(),
//             ),
//             onChanged: (value) {
//               tempReferenceNumber = value.trim();
//             },
//           ),
//           actions: <Widget>[
//             TextButton(
//               child: const Text('Cancel'),
//               onPressed: () {
//                 // If cancelled, delete the temporary file
//                 File(videoFile.path).deleteSync();
//                 setState(() => _statusMessage = 'Recording cancelled/discarded.');
//                 Navigator.of(context).pop();
//               },
//             ),
//             ElevatedButton(
//               onPressed: () async {
//                 if (tempReferenceNumber.isEmpty) {
//                   _showSnackBar('Reference number is required');
//                 } else {
//                   setState(() => _referenceNumber = tempReferenceNumber);
//                   Navigator.of(context).pop();
//                   await _saveVideoWithReference(videoFile);
//                 }
//               },
//               child: const Text('Save'),
//             ),
//           ],
//         );
//       },
//     );
//   }
//
//   Future<void> _saveVideoWithReference(XFile videoFile) async {
//     try {
//       final directory = await getApplicationDocumentsDirectory();
//       // Generate a clean timestamp for the filename
//       final timestamp = DateTime.now().toIso8601String().replaceAll(RegExp(r'[:\.]'), '-').split('-').take(3).join('_');
//       final safeRef = _referenceNumber.replaceAll(RegExp(r'[^\w-]'), '_'); // Sanitize reference number
//       final newFileName = 'ref_${safeRef}_$timestamp.mp4';
//       final newPath = path.join(directory.path, newFileName);
//
//       // Move the temporary file to the final destination
//       await File(videoFile.path).copy(newPath);
//
//       setState(() {
//         _statusMessage = 'Video saved: $newFileName';
//         _referenceNumber = ''; // Clear reference for next recording
//       });
//       _showSnackBar('Video saved successfully!');
//       print('Video saved to: $newPath');
//     } catch (e) {
//       _showSnackBar('Error saving file: $e');
//     }
//   }
//
//   void _showSnackBar(String message) {
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
//   }
//
//   // --- UI Build Method ---
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Video Recorder', style: TextStyle(fontWeight: FontWeight.bold)),
//         backgroundColor: Colors.black45, // Darker app bar
//       ),
//       body: FutureBuilder<void>(
//         future: _initializeControllerFuture,
//         builder: (context, snapshot) {
//           if (snapshot.connectionState == ConnectionState.done) {
//             if (_controller != null && _controller!.value.isInitialized) {
//               // Stack layout to overlay controls on the camera preview
//               return Stack(
//                 children: [
//                   // 1. Camera Preview (Full Screen)
//                   Positioned.fill(
//                     child: AspectRatio(
//                       aspectRatio: _controller!.value.aspectRatio,
//                       child: CameraPreview(_controller!),
//                     ),
//                   ),
//
//                   // 2. Top Status Bar
//                   Align(
//                     alignment: Alignment.topCenter,
//                     child: Container(
//                       padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
//                       color: Colors.black54,
//                       width: double.infinity,
//                       child: Text(
//                         _statusMessage,
//                         textAlign: TextAlign.center,
//                         style: const TextStyle(color: Colors.white, fontSize: 16.0),
//                       ),
//                     ),
//                   ),
//
//                   // 3. Recording Indicator (If recording)
//                   if (_isRecording)
//                     Align(
//                       alignment: Alignment.topLeft,
//                       child: Padding(
//                         padding: const EdgeInsets.all(8.0),
//                         child: Row(
//                           children: [
//                             const Icon(Icons.fiber_manual_record, color: Colors.red, size: 24),
//                             const SizedBox(width: 4),
//                             Text('REC', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white)),
//                           ],
//                         ),
//                       ),
//                     ),
//
//                   // 4. Control Button (Bottom Center)
//                   Align(
//                     alignment: Alignment.bottomCenter,
//                     child: Padding(
//                       padding: const EdgeInsets.only(bottom: 40.0),
//                       child: GestureDetector(
//                         onTap: _isRecording ? _stopRecording : _startRecording,
//                         child: Container(
//                           width: 80,
//                           height: 80,
//                           decoration: BoxDecoration(
//                             shape: BoxShape.circle,
//                             color: _isRecording ? Colors.red : Colors.white,
//                             border: Border.all(
//                               color: _isRecording ? Colors.redAccent : Colors.grey,
//                               width: 5,
//                             ),
//                           ),
//                           child: Center(
//                             child: Icon(
//                               _isRecording ? Icons.stop : Icons.videocam,
//                               color: _isRecording ? Colors.white : Colors.black,
//                               size: 40,
//                             ),
//                           ),
//                         ),
//                       ),
//                     ),
//                   ),
//                 ],
//               );
//             } else {
//               return const Center(child: Text('Camera not initialized', style: TextStyle(color: Colors.white)));
//             }
//           } else {
//             return const Center(child: CircularProgressIndicator());
//           }
//         },
//       ),
//     );
//   }
// }

// ... (main, MyApp, VideoRecorderScreen classes remain the same) ...

class _VideoRecorderScreenState extends State<VideoRecorderScreen> {
  // ... (existing variables) ...
  HttpServer? _server; // Holds the reference to the local HTTP server
  String _localIpAddress = ''; // Stores the device's local IP
  final int _serverPort = 8080; // The port for the web server
  CameraController? _controller;
  late Future<void> _initializeControllerFuture;
  String _statusMessage = 'Ready to record';
  bool _isRecording = false;
  String _referenceNumber = '';

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }
  // ... (existing initState, initializeCamera, dispose methods) ...

  @override
  void dispose() {
    _controller?.dispose();
    _stopFileServer(); // Stop the server when the screen is disposed
    super.dispose();
  }

  void _initializeCamera() {
    if (widget.cameras.isEmpty) {
      _statusMessage = 'No cameras available';
      return;
    }
    // Prioritize a back camera if available, otherwise use the first one.
    final backCamera = widget.cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.back,
      orElse: () => widget.cameras.first,
    );

    _controller = CameraController(
      backCamera,
      ResolutionPreset.high, // Increased resolution for better quality
      enableAudio: true,
    );
    _initializeControllerFuture = _controller!.initialize().catchError((e) {
      _showSnackBar('Camera initialization failed: $e');
    });
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // ... (existing _startRecording, _stopRecording, _promptForReferenceNumber,
  //      _saveVideoWithReference, _showSnackBar methods remain the same) ...

  // =======================================================================
  // NEW: FILE SERVER LOGIC
  // =======================================================================

  Future<void> _startFileServer() async {
    if (_server != null) {
      _showSnackBar('File server is already running.');
      return;
    }

    try {
      final info = NetworkInfo();
      final wifiIP = await info.getWifiIP();

      if (wifiIP == null) {
        _showSnackBar('Error: Not connected to Wi-Fi.');
        return;
      }

      // Bind the server to the IP address and port
      final server = await HttpServer.bind(
        InternetAddress.anyIPv4,
        _serverPort,
      );
      _server = server;
      _localIpAddress = wifiIP;
      final serverUrl = 'http://$_localIpAddress:$_serverPort'; // The address to access

      await Clipboard.setData(ClipboardData(text: serverUrl));
      // ----------------------------------------------------

      setState(() {
        _statusMessage = 'Server running: $serverUrl (Copied to clipboard)';
      });

      _showSnackBar('Server started! Address copied to clipboard. Share this link on your local network.');
      print('HTTP Server running on: $serverUrl');
      print('HTTP Server running on: http://$_localIpAddress:$_serverPort');

      // Handle incoming requests
      await for (var request in server) {
        _handleRequest(request);
      }
    } catch (e) {
      _showSnackBar('Failed to start server: $e');
      print('Server error: $e');
      _server = null;
      setState(() {
        _statusMessage = 'Server stopped or failed.';
      });
    }
  }

  // Future<void> _handleRequest(HttpRequest request) async {
  //   final uri = request.uri;
  //   final directory = await getApplicationDocumentsDirectory();
  //   final videosPath = directory.path;
  //   final files = await directory
  //       .list()
  //       .where((e) => e.path.endsWith('.mp4'))
  //       .toList();
  //
  //   if (uri.path == '/') {
  //     // 1. Serve the main file list page
  //     _serveFileList(request, files, _localIpAddress, _serverPort);
  //   } else if (uri.path.startsWith('/download/')) {
  //     // 2. Serve the actual file for download
  //     final fileName = uri.pathSegments.last;
  //     final filePath = path.join(videosPath, fileName);
  //     final file = File(filePath);
  //
  //     if (await file.exists()) {
  //       await _serveFile(request, file);
  //     } else {
  //       request.response.statusCode = HttpStatus.notFound;
  //       request.response.write('File not found');
  //       await request.response.close();
  //     }
  //   } else {
  //     // 3. Handle 404
  //     request.response.statusCode = HttpStatus.notFound;
  //     request.response.write('Not Found');
  //     await request.response.close();
  //   }
  // }

  // Inside _VideoRecorderScreenState class

  Future<void> _handleRequest(HttpRequest request) async {
    final uri = request.uri;
    final directory = await getApplicationDocumentsDirectory();
    final videosPath = directory.path;
    final files = await directory.list().where((e) => e.path.endsWith('.mp4')).toList();

    if (uri.path == '/') {
      // 1. Serve the main file list page
      _serveFileList(request, files, _localIpAddress, _serverPort);
    } else if (uri.path.startsWith('/download/')) {
      // 2. Serve the actual file for download
      final fileName = uri.pathSegments.last;
      final filePath = path.join(videosPath, fileName);
      final file = File(filePath);

      if (await file.exists()) {
        await _serveFile(request, file);
      } else {
        request.response.statusCode = HttpStatus.notFound;
        request.response.write('File not found');
        await request.response.close();
      }
    } else if (uri.path.startsWith('/delete/')) { // NEW: Deletion Route
      final fileName = uri.pathSegments.last;
      await _deleteFile(request, fileName, videosPath);
    } else {
      // 3. Handle 404
      request.response.statusCode = HttpStatus.notFound;
      request.response.write('Not Found');
      await request.response.close();
    }
  }

  // Inside _VideoRecorderScreenState class

  Future<void> _deleteFile(HttpRequest request, String fileName, String videosPath) async {
    final filePath = path.join(videosPath, fileName);
    final file = File(filePath);

    request.response.headers.contentType = ContentType.html;

    try {
      if (await file.exists()) {
        await file.delete();
        request.response.write('''
        <h1>File Deleted</h1>
        <p>File "$fileName" has been successfully deleted from the device.</p>
        <p><a href="/">Go back to list</a></p>
      ''');
      } else {
        request.response.statusCode = HttpStatus.notFound;
        request.response.write('''
        <h1>Error</h1>
        <p>File "$fileName" not found.</p>
        <p><a href="/">Go back to list</a></p>
      ''');
      }
    } catch (e) {
      request.response.statusCode = HttpStatus.internalServerError;
      request.response.write('''
      <h1>Error</h1>
      <p>Failed to delete file "$fileName": $e</p>
      <p><a href="/">Go back to list</a></p>
    ''');
      print('Error deleting file: $e');
    }

    // Refresh the file list on the app side (optional but helpful)
    setState(() {
      _statusMessage = 'File deleted: $fileName. Refreshing server list.';
    });

    await request.response.close();
  }



  // void _serveFileList(HttpRequest request, List<FileSystemEntity> files, String ip, int port) {
  //   request.response.headers.contentType = ContentType.html;
  //
  //   final fileLinks = files.map((file) {
  //     final fileName = path.basename(file.path);
  //     // Modified: Added Delete link
  //     return '''
  //     <li>
  //       <a href="http://$ip:$port/download/$fileName">Download: $fileName</a>
  //       <span style="float:right;">
  //         <a href="http://$ip:$port/delete/$fileName" onclick="return confirm('Are you sure you want to delete $fileName? ONLY DELETE AFTER SUCCESSFUL TRANSFER!');" style="color: #e74c3c;">[DELETE]</a>
  //       </span>
  //     </li>
  //   ''';
  //   }).join('\n');
  // }
// ... (rest of the _serveFileList method remains the same) ...

  void _serveFileList(
    HttpRequest request,
    List<FileSystemEntity> files,
    String ip,
    int port,
  ) {
    request.response.headers.contentType = ContentType.html;

    final fileLinks = files
        .map((file) {
          final fileName = path.basename(file.path);
          return '''
          <li class="file-item">
        <a class="filename-link" href="http://$ip:$port/download/$fileName">
          $fileName
        </a>
        <a class="delete-btn" href="http://$ip:$port/delete/$fileName" 
           onclick="return confirm('Are you sure you want to delete $fileName? ONLY DELETE AFTER SUCCESSFUL TRANSFER!');">
          [DELETE]
        </a>
      </li>
          ''';
        })
        .join('\n');

    final htmlContent =
        '''
      <!DOCTYPE html>
      <html>
      <head>
          <title>Video Downloads</title>
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <style>
            body { font-family: sans-serif; margin: 20px; background-color: #f4f4f9; color: #333; }
            h1 { color: #2c3e50; }
            ul { list-style: none; padding: 0; }
            
            /* CSS for the new layout */
            li.file-item { 
                display: flex; /* Use Flexbox for alignment */
                justify-content: space-between; /* Space out the main link and the button */
                align-items: flex-start; /* Align items to the top (important for wrapping) */
                background: #fff; 
                margin-bottom: 10px; 
                padding: 15px; 
                border-radius: 8px; 
                box-shadow: 0 2px 4px rgba(0,0,0,0.1); 
            }
            
            a.filename-link { 
                flex-grow: 1; /* Allows the link to take up all available space */
                margin-right: 15px; /* Add some space between link and button */
                word-wrap: break-word; /* Ensures long file names break and wrap */
                overflow-wrap: break-word; 
                text-decoration: none; 
                color: #3498db; 
                font-weight: bold;
            }
            
            a.delete-btn {
                flex-shrink: 0; /* Prevents the button from shrinking */
                white-space: nowrap; /* Ensures the delete text stays on one line */
                color: #e74c3c; /* Red color for delete action */
                text-decoration: none;
                font-weight: bold;
                padding-top: 2px; /* Slight adjustment for visual alignment */
            }
            
            a:hover { color: #2980b9; text-decoration: underline; }
            .status { margin-top: 20px; padding: 10px; background-color: #e74c3c; color: white; border-radius: 5px; }
        </style>
      </head>
      <body>
          <h1>Video Files on Device</h1>
          <p>Click a link to download the video file.</p>
          ${files.isEmpty ? '<p class="status">No videos found in app storage.</p>' : '<ul>$fileLinks</ul>'}
          <p><a href="#" onclick="window.location.reload();">Refresh List</a></p>
      </body>
      </html>
    ''';
    request.response.write(htmlContent);
    request.response.close();
  }

  Future<void> _serveFile(HttpRequest request, File file) async {
    request.response.headers.contentType = ContentType('video', 'mp4');
    request.response.headers.contentLength = await file.length();
    request.response.headers.set(
      'Content-Disposition',
      'attachment; filename="${path.basename(file.path)}"',
    );

    try {
      await request.response.addStream(file.openRead());
    } catch (e) {
      print('Error serving file: $e');
    } finally {
      await request.response.close();
    }
  }

  void _stopFileServer() {
    if (_server != null) {
      _server!.close(force: true);
      _server = null;
      _localIpAddress = '';
      setState(() {
        _statusMessage = 'Server stopped.';
      });
      _showSnackBar('File server stopped.');
    }
  }

  // =======================================================================
  // UPDATED BUILD METHOD (Add Transfer Button)
  // =======================================================================

  @override
  Widget build(BuildContext context) {
    // ... (rest of the FutureBuilder and Stack setup) ...
    // ... (Inside the Stack, before the final Align for the Record Button) ...

    return Scaffold(
      // ... (AppBar and FutureBuilder structure) ...
      appBar: AppBar(),
      body: FutureBuilder<void>(
        future: _initializeControllerFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            if (_controller != null && _controller!.value.isInitialized) {
              return Stack(
                children: [
                  // 1. Camera Preview (Full Screen)
                  Positioned.fill(
                    child: AspectRatio(
                      aspectRatio: _controller!.value.aspectRatio,
                      child: CameraPreview(_controller!),
                    ),
                  ),

                  // 2. Top Status Bar
                  Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8.0,
                        horizontal: 16.0,
                      ),
                      color: Colors.black54,
                      width: double.infinity,
                      child: Text(
                        _statusMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16.0,
                        ),
                      ),
                    ),
                  ),

                  // 3. Recording Indicator (If recording) - KEEP THIS
                  if (_isRecording)
                    Align(
                      alignment: Alignment.topLeft,
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.fiber_manual_record,
                              color: Colors.red,
                              size: 24,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'REC',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // NEW: File Transfer Button (Bottom Left)
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 40.0, left: 16.0),
                      child: FloatingActionButton(
                        heroTag: "TransferBtn",
                        mini: true,
                        backgroundColor: _server != null
                            ? Colors.orange
                            : Colors.blueGrey,
                        onPressed: _server != null
                            ? _stopFileServer
                            : _startFileServer,
                        child: Icon(
                          _server != null ? Icons.wifi_off : Icons.wifi,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  // 4. Control Button (Bottom Center) - KEEP THIS
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 40.0),
                      child: GestureDetector(
                        onTap: _isRecording ? _stopRecording : _startRecording,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isRecording ? Colors.red : Colors.white,
                            border: Border.all(
                              color: _isRecording
                                  ? Colors.redAccent
                                  : Colors.grey,
                              width: 5,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              _isRecording ? Icons.stop : Icons.videocam,
                              color: _isRecording ? Colors.white : Colors.black,
                              size: 40,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            } else {
              return const Center(
                child: Text(
                  'Camera not initialized',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }
          } else {
            return const Center(child: CircularProgressIndicator());
          }
        },
      ),
    );
  }

  Future<void> _startRecording() async {
    try {
      await _initializeControllerFuture;
      if (!_controller!.value.isInitialized) {
        _showSnackBar('Camera not initialized');
        return;
      }

      await _controller!.startVideoRecording();
      setState(() {
        _isRecording = true;
        _statusMessage = 'Recording...';
      });
    } catch (e) {
      _showSnackBar('Error starting recording: $e');
    }
  }

  Future<void> _stopRecording() async {
    if (!_controller!.value.isRecordingVideo) {
      return;
    }

    try {
      final videoFile = await _controller!.stopVideoRecording();
      setState(() {
        _isRecording = false;
        _statusMessage = 'Stopping...';
      });

      // Show dialog to get reference number before saving
      await _promptForReferenceNumber(videoFile);
    } catch (e) {
      _showSnackBar('Error stopping recording: $e');
    }
  }

  Future<void> _promptForReferenceNumber(XFile videoFile) async {
    String tempReferenceNumber = '';
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Enter Reference Number'),
          content: TextField(
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'e.g., Incident-2024-001',
              border: OutlineInputBorder(),
            ),
            onChanged: (value) {
              tempReferenceNumber = value.trim();
            },
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                // If cancelled, delete the temporary file
                File(videoFile.path).deleteSync();
                setState(
                  () => _statusMessage = 'Recording cancelled/discarded.',
                );
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton(
              onPressed: () async {
                if (tempReferenceNumber.isEmpty) {
                  _showSnackBar('Reference number is required');
                } else {
                  setState(() => _referenceNumber = tempReferenceNumber);
                  Navigator.of(context).pop();
                  await _saveVideoWithReference(videoFile);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _saveVideoWithReference(XFile videoFile) async {
    final directory = await getApplicationDocumentsDirectory();

    final timestamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '')
        .split('.')
        .first;

    final newFileName = 'ref_${_referenceNumber}_$timestamp.mp4';

    final newPath = path.join(directory.path, newFileName);

    final newFile = await File(videoFile.path).copy(newPath);

    print('Video saved to: $newPath'); // Log for debugging

    // If you want to save to gallery, use gallery_saver package and await GallerySaver.saveVideo(newPath);
  }
}
