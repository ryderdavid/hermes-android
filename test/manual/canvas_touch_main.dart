// A manual check, not part of the app: loads the bundled canvas page in a
// TrustedHostView with the sample document, and lists the messages the page
// sends. Used for task 6.2 (touch check on a device):
//
//   flutter run -t test/manual/canvas_touch_main.dart -d <device>
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_controller.dart';
import 'package:hermes_android/core/widgets/trusted_host_view.dart';

import 'canvas_sample_init.dart';

void main() => runApp(const MaterialApp(home: CanvasTouchCheck()));

class CanvasTouchCheck extends StatefulWidget {
  const CanvasTouchCheck({super.key});

  @override
  State<CanvasTouchCheck> createState() => _CanvasTouchCheckState();
}

class _CanvasTouchCheckState extends State<CanvasTouchCheck> {
  final TrustedHostController _controller = TrustedHostController();
  final Map<String, int> _counts = {};
  String _last = '';
  String _status = 'loading';
  final Set<int> _down = {};
  int _maxDown = 0;

  @override
  void initState() {
    super.initState();
    _controller.messages.listen((message) async {
      if (message.type == 'ready') {
        final sent = await _controller.send(
          jsonDecode(canvasSampleInit) as Map<String, dynamic>,
        );
        _status =
            'ready ${message.fields['engine']} '
            '${message.fields['engine_version']}, init sent: $sent';
      }
      if (!mounted) return;
      setState(() {
        _counts[message.type] = (_counts[message.type] ?? 0) + 1;
        final text = jsonEncode(message.fields);
        _last =
            '${message.type} ${text.length > 160 ? text.substring(0, 160) : text}';
      });
    });
    _controller
        .load('assets/canvas/index.html', channelId: _controller.channelId)
        .then((ok) {
          if (mounted && !ok) setState(() => _status = 'load refused');
        });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Listener(
                // Diagnostic: how many pointers Flutter sees over the view.
                onPointerDown: (e) => setState(() {
                  _down.add(e.pointer);
                  if (_down.length > _maxDown) _maxDown = _down.length;
                }),
                onPointerUp: (e) => setState(() => _down.remove(e.pointer)),
                onPointerCancel: (e) => setState(() => _down.remove(e.pointer)),
                child: TrustedHostView(controller: _controller),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                '$_status max pointers $_maxDown\nreceived $_counts dropped ${_controller.droppedMessages}\n$_last',
                key: const Key('bridge-log'),
                maxLines: 5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
