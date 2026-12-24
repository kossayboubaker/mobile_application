package tn.esprit.projetmobile

import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.pose.Pose
import com.google.mlkit.vision.pose.PoseDetection
import com.google.mlkit.vision.pose.PoseDetector
import com.google.mlkit.vision.pose.PoseLandmark
import com.google.mlkit.vision.pose.defaults.PoseDetectorOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.nio.ByteBuffer

class MainActivity : FlutterActivity() {
    private val channelName = "sport_energy/camera_pose"
    private var detector: PoseDetector? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startLivePose" -> {
                        try {
                            detector?.close()
                            val options = PoseDetectorOptions.Builder()
                                .setDetectorMode(PoseDetectorOptions.STREAM_MODE)
                                .build()
                            detector = PoseDetection.getClient(options)
                            result.success(null)
                        } catch (error: Exception) {
                            result.error("POSE_INIT", error.message, null)
                        }
                    }

                    "stopLivePose" -> {
                        detector?.close()
                        detector = null
                        result.success(null)
                    }

                    "processLivePoseFrame" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val width = call.argument<Int>("width") ?: 0
                        val height = call.argument<Int>("height") ?: 0
                        val rotation = call.argument<Int>("rotationDegrees") ?: 0
                        val active = detector
                        if (active == null || bytes == null || width <= 0 || height <= 0) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        val buffer = ByteBuffer.allocateDirect(bytes.size)
                        buffer.put(bytes)
                        buffer.rewind()
                        val image = InputImage.fromByteBuffer(
                            buffer,
                            width,
                            height,
                            rotation,
                            InputImage.IMAGE_FORMAT_NV21,
                        )
                        active.process(image)
                            .addOnSuccessListener { pose -> result.success(poseToMap(pose)) }
                            .addOnFailureListener { error ->
                                result.error("POSE_PROCESS", error.message, null)
                            }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        detector?.close()
        detector = null
        super.onDestroy()
    }

    private fun poseToMap(pose: Pose): Map<String, Map<String, Double>> {
        val landmarks = pose.allPoseLandmarks
        val output = HashMap<String, Map<String, Double>>()
        val wanted = mapOf(
            PoseLandmark.LEFT_SHOULDER to "leftShoulder",
            PoseLandmark.RIGHT_SHOULDER to "rightShoulder",
            PoseLandmark.LEFT_ELBOW to "leftElbow",
            PoseLandmark.RIGHT_ELBOW to "rightElbow",
            PoseLandmark.LEFT_WRIST to "leftWrist",
            PoseLandmark.RIGHT_WRIST to "rightWrist",
            PoseLandmark.LEFT_HIP to "leftHip",
            PoseLandmark.RIGHT_HIP to "rightHip",
            PoseLandmark.LEFT_KNEE to "leftKnee",
            PoseLandmark.RIGHT_KNEE to "rightKnee",
            PoseLandmark.LEFT_ANKLE to "leftAnkle",
            PoseLandmark.RIGHT_ANKLE to "rightAnkle",
        )
        for (landmark in landmarks) {
            val name = wanted[landmark.landmarkType] ?: continue
            output[name] = mapOf(
                "x" to landmark.position.x.toDouble(),
                "y" to landmark.position.y.toDouble(),
                "confidence" to landmark.inFrameLikelihood.toDouble().coerceIn(0.0, 1.0),
            )
        }
        return output
    }
}
