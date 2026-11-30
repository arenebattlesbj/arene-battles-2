package com.arene.arene_mobile

import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.segmentation.Segmentation
import com.google.mlkit.vision.segmentation.selfie.SelfieSegmenterOptions
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Détourage du Studio Arène, sans passer par un paquet Flutter : ML Kit est appelé ici et Flutter
 * reçoit directement deux images prêtes à afficher (octets RGBA), au lieu de 65 000 nombres à convertir.
 *  - « person » : la personne, avec un bord serré et adouci (le mur de la pièce ne transparaît plus) ;
 *  - « rim » : la bande du contour, où Flutter pose le liseré lumineux du camp.
 * Le masque est lissé avec l'image précédente pour éviter qu'il ne tremble.
 */
class StudioSegmenter : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "arene/studio"
        private const val SMOOTHING = 0.3f // part de l'image précédente dans le masque
    }

    private val segmenter = Segmentation.getClient(
        SelfieSegmenterOptions.Builder()
            .setDetectorMode(SelfieSegmenterOptions.STREAM_MODE)
            .enableRawSizeMask()
            .build(),
    )
    private var previous: FloatArray? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "segment" -> segment(call, result)
            "reset" -> {
                previous = null
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun segment(call: MethodCall, result: MethodChannel.Result) {
        val bytes = call.argument<ByteArray>("bytes")
        val width = call.argument<Int>("width")
        val height = call.argument<Int>("height")
        val rotation = call.argument<Int>("rotation")
        if (bytes == null || width == null || height == null || rotation == null) {
            result.error("arguments", "bytes, width, height et rotation sont requis", null)
            return
        }
        val brightness = lumaMean(bytes, width * height)
        val image = InputImage.fromByteArray(bytes, width, height, rotation, InputImage.IMAGE_FORMAT_NV21)
        segmenter.process(image)
            .addOnSuccessListener { mask ->
                val w = mask.width
                val h = mask.height
                val n = w * h
                val confidence = FloatArray(n)
                mask.buffer.rewind()
                mask.buffer.asFloatBuffer().get(confidence)
                val last = previous
                if (last != null && last.size == n) {
                    for (i in 0 until n) confidence[i] = confidence[i] * (1 - SMOOTHING) + last[i] * SMOOTHING
                }
                previous = confidence

                val person = ByteArray(n * 4)
                val rim = ByteArray(n * 4)
                var inside = 0
                var sumX = 0L
                var top = h
                for (y in 0 until h) {
                    for (x in 0 until w) {
                        val i = y * w + x
                        val c = confidence[i]
                        val body = smoothstep(0.45f, 0.75f, c)
                        val edge = smoothstep(0.2f, 0.45f, c) * (1f - smoothstep(0.6f, 0.85f, c))
                        // Blanc prémultiplié (couleur = opacité) : un pixel transparent est vraiment vide,
                        // sinon certains moteurs graphiques le peignent en blanc.
                        val p = i * 4
                        val b = (body * 255f).toInt().toByte()
                        person[p] = b; person[p + 1] = b; person[p + 2] = b; person[p + 3] = b
                        val e = (edge * 255f).toInt().toByte()
                        rim[p] = e; rim[p + 1] = e; rim[p + 2] = e; rim[p + 3] = e
                        if (c > 0.5f) {
                            inside++
                            sumX += x
                            if (y < top) top = y
                        }
                    }
                }
                result.success(
                    mapOf(
                        "width" to w,
                        "height" to h,
                        "person" to person,
                        "rim" to rim,
                        "coverage" to inside.toDouble() / n,
                        "centerX" to (if (inside == 0) 0.5 else sumX.toDouble() / inside / w),
                        "top" to top.toDouble() / h,
                        "brightness" to brightness,
                    ),
                )
            }
            .addOnFailureListener { e -> result.error("segmentation", e.message, null) }
    }

    /** Luminosité moyenne de l'image (plan Y du NV21), un pixel sur 64. */
    private fun lumaMean(bytes: ByteArray, count: Int): Double {
        var sum = 0L
        var n = 0
        var i = 0
        while (i < count && i < bytes.size) {
            sum += bytes[i].toInt() and 0xFF
            n++
            i += 64
        }
        return if (n == 0) 0.0 else sum.toDouble() / n
    }

    private fun smoothstep(edge0: Float, edge1: Float, x: Float): Float {
        val t = ((x - edge0) / (edge1 - edge0)).coerceIn(0f, 1f)
        return t * t * (3 - 2 * t)
    }
}
