import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/widgets/common/video_player_widget.dart';
import 'package:video_player/video_player.dart';

void main() {
  testWidgets('empty videoUrl renders nothing and no player',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: VideoPlayerWidget(videoUrl: ''))),
    );

    expect(find.byType(VideoPlayer), findsNothing);
    expect(find.byType(SizedBox), findsWidgets);
    expect(find.byIcon(Icons.videocam_off), findsNothing);
  });

  testWidgets('non-empty videoUrl builds the first frame without throwing',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: VideoPlayerWidget(videoUrl: 'https://example.com/x.mp4'),
        ),
      ),
    );
    // Only one synchronous frame: the controller initialize() future is still
    // pending, so no platform channel has resolved and no VideoPlayer is
    // rendered yet.
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(VideoPlayer), findsNothing);
  });
}
