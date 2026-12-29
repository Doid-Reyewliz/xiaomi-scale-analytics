package com.example.xiaomi_scale_analytics

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.media.ToneGenerator
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.Log
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.min
import kotlin.math.sin
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.ContextCompat
import java.io.File
import java.io.FileOutputStream
import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.PermissionController
import androidx.health.connect.client.permission.HealthPermission
import androidx.health.connect.client.records.BasalMetabolicRateRecord
import androidx.health.connect.client.records.BodyFatRecord
import androidx.health.connect.client.records.BodyWaterMassRecord
import androidx.health.connect.client.records.BoneMassRecord
import androidx.health.connect.client.records.LeanBodyMassRecord
import androidx.health.connect.client.records.Record
import androidx.health.connect.client.records.SleepSessionRecord
import androidx.health.connect.client.records.StepsRecord
import androidx.health.connect.client.records.WeightRecord
import androidx.health.connect.client.records.metadata.Device
import androidx.health.connect.client.records.metadata.Metadata
import androidx.health.connect.client.request.ReadRecordsRequest
import androidx.health.connect.client.time.TimeRangeFilter
import androidx.health.connect.client.units.Mass
import androidx.health.connect.client.units.Percentage
import androidx.health.connect.client.units.Power
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.time.Duration
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter

class MainActivity : FlutterFragmentActivity() {
    private val soundChannelName = "com.example.xiaomi_scale_analytics/sound"
    private val themeChannelName = "com.example.xiaomi_scale_analytics/theme"
    private val healthChannelName = "com.example.xiaomi_scale_analytics/health_connect"
    private val backupPickerChannelName = "com.example.xiaomi_scale_analytics/backup_picker"
    private val avatarPickerChannelName = "com.example.xiaomi_scale_analytics/avatar_picker"

    private val mainHandler = Handler(Looper.getMainLooper())
    private val activityScope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private val isoDateFormatter: DateTimeFormatter = DateTimeFormatter.ISO_LOCAL_DATE

    private var activeToneGenerator: ToneGenerator? = null
    private var activeAudioTrack: AudioTrack? = null
    private val completionChimePcm: ShortArray by lazy { generateCompletionChimePcm() }
    private val releaseRunnable = Runnable {
        releaseActiveAudio()
    }

    private val healthPermissions: Set<String> = setOf(
        HealthPermission.getWritePermission(WeightRecord::class),
        HealthPermission.getWritePermission(BodyFatRecord::class),
        HealthPermission.getWritePermission(LeanBodyMassRecord::class),
        HealthPermission.getWritePermission(BoneMassRecord::class),
        HealthPermission.getWritePermission(BodyWaterMassRecord::class),
        HealthPermission.getWritePermission(BasalMetabolicRateRecord::class),
        HealthPermission.getReadPermission(StepsRecord::class),
        HealthPermission.getReadPermission(SleepSessionRecord::class),
    )

    private var pendingPermissionResult: MethodChannel.Result? = null
    private lateinit var requestHealthPermissionsLauncher: ActivityResultLauncher<Set<String>>

    private var pendingBackupPickResult: MethodChannel.Result? = null
    private lateinit var openJsonBackupLauncher: ActivityResultLauncher<Array<String>>

    private var pendingAvatarPickResult: MethodChannel.Result? = null
    private lateinit var pickAvatarLauncher: ActivityResultLauncher<PickVisualMediaRequest>

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pickAvatarLauncher = registerForActivityResult(
            ActivityResultContracts.PickVisualMedia(),
        ) { uri ->
            val pending = pendingAvatarPickResult
            pendingAvatarPickResult = null
            if (pending == null) return@registerForActivityResult
            if (uri == null) {
                pending.success(null)
                return@registerForActivityResult
            }
            activityScope.launch {
                try {
                    val savedPath = withContext(Dispatchers.IO) {
                        saveCroppedAvatar(uri)
                    }
                    pending.success(savedPath)
                } catch (e: Exception) {
                    pending.error("AVATAR_PICK_ERROR", e.message, null)
                }
            }
        }
        openJsonBackupLauncher = registerForActivityResult(
            ActivityResultContracts.OpenDocument(),
        ) { uri ->
            val pending = pendingBackupPickResult
            pendingBackupPickResult = null
            if (pending == null) return@registerForActivityResult
            if (uri == null) {
                pending.success(null)
                return@registerForActivityResult
            }
            activityScope.launch {
                try {
                    val tempFile = withContext(Dispatchers.IO) {
                        val out = File(cacheDir, "restore_backup_${System.currentTimeMillis()}.json")
                        contentResolver.openInputStream(uri)?.use { input ->
                            out.outputStream().use { output -> input.copyTo(output) }
                        } ?: throw IllegalStateException("Unable to read selected file")
                        out
                    }
                    pending.success(tempFile.absolutePath)
                } catch (e: Exception) {
                    pending.error("BACKUP_PICK_ERROR", e.message, null)
                }
            }
        }
        requestHealthPermissionsLauncher = registerForActivityResult(
            PermissionController.createRequestPermissionResultContract(),
        ) { granted ->
            val pending = pendingPermissionResult
            pendingPermissionResult = null
            if (pending != null) {
                val hasWeight = granted.contains(
                    HealthPermission.getWritePermission(WeightRecord::class),
                )
                val hasSteps = granted.contains(
                    HealthPermission.getReadPermission(StepsRecord::class),
                )
                val hasSleep = granted.contains(
                    HealthPermission.getReadPermission(SleepSessionRecord::class),
                )
                pending.success(
                    mapOf(
                        "granted" to (granted.containsAll(healthPermissions) || hasWeight || hasSteps || hasSleep),
                        "hasAllPermissions" to granted.containsAll(healthPermissions),
                        "hasWeightPermission" to hasWeight,
                        "hasActivityReadPermission" to (hasSteps || hasSleep),
                        "grantedCount" to granted.intersect(healthPermissions).size,
                        "requiredCount" to healthPermissions.size,
                    ),
                )
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, soundChannelName).setMethodCallHandler { call, result ->
            if (call.method == "playCompletionSound") {
                result.success(playCompletionTone())
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(messenger, themeChannelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDynamicSeedColor" -> result.success(readDynamicSeedColor())
                "getDynamicPalette" -> result.success(readDynamicPalette())
                "getSystemColorSchemes" -> result.success(readSystemColorSchemes())
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, backupPickerChannelName).setMethodCallHandler { call, result ->
            if (call.method == "pickJsonBackupFile") {
                if (pendingBackupPickResult != null) {
                    result.error("PICK_IN_PROGRESS", "File picker already open", null)
                } else {
                    pendingBackupPickResult = result
                    try {
                        openJsonBackupLauncher.launch(arrayOf("application/json", "text/plain", "*/*"))
                    } catch (e: Exception) {
                        pendingBackupPickResult = null
                        result.error("PICK_LAUNCH_ERROR", e.message, null)
                    }
                }
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(messenger, avatarPickerChannelName).setMethodCallHandler { call, result ->
            if (call.method == "pickAvatarImage") {
                if (pendingAvatarPickResult != null) {
                    result.error("PICK_IN_PROGRESS", "Avatar picker already open", null)
                } else {
                    pendingAvatarPickResult = result
                    try {
                        pickAvatarLauncher.launch(
                            PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly),
                        )
                    } catch (e: Exception) {
                        pendingAvatarPickResult = null
                        result.error("PICK_LAUNCH_ERROR", e.message, null)
                    }
                }
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(messenger, healthChannelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "getStatus" -> handleHealthStatus(result)
                "requestPermissions" -> handleRequestHealthPermissions(result)
                "syncMeasurements" -> {
                    @Suppress("UNCHECKED_CAST")
                    val items = call.argument<List<Map<String, Any?>>>("measurements")
                        ?: emptyList()
                    handleSyncMeasurements(items, result)
                }
                "readActivitySummary" -> {
                    val startMs = (call.argument<Number>("startMs"))?.toLong()
                    val endMs = (call.argument<Number>("endMs"))?.toLong()
                    if (startMs == null || endMs == null) {
                        result.error("INVALID_ARGS", "startMs and endMs are required", null)
                    } else {
                        handleReadActivitySummary(startMs, endMs, result)
                    }
                }
                "openSettings" -> {
                    result.success(openHealthConnectSettings())
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun saveCroppedAvatar(uri: Uri): String {
        val rawBitmap: Bitmap = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val source = ImageDecoder.createSource(contentResolver, uri)
            ImageDecoder.decodeBitmap(source) { decoder, info, _ ->
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                val minSide = min(info.size.width, info.size.height)
                if (minSide > 1024) {
                    val sample = (minSide / 512).coerceAtLeast(1)
                    decoder.setTargetSampleSize(sample)
                }
            }
        } else {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, bounds) }
            val minSide = min(bounds.outWidth, bounds.outHeight).coerceAtLeast(1)
            val opts = BitmapFactory.Options().apply {
                inSampleSize = if (minSide > 1024) (minSide / 512).coerceAtLeast(1) else 1
            }
            contentResolver.openInputStream(uri)?.use {
                BitmapFactory.decodeStream(it, null, opts)
            } ?: throw IllegalStateException("Unable to decode selected image")
        }

        val side = min(rawBitmap.width, rawBitmap.height).coerceAtLeast(1)
        val x = ((rawBitmap.width - side) / 2).coerceAtLeast(0)
        val y = ((rawBitmap.height - side) / 2).coerceAtLeast(0)
        val square = Bitmap.createBitmap(rawBitmap, x, y, side, side)
        val finalBitmap = if (side != 512) {
            Bitmap.createScaledBitmap(square, 512, 512, true)
        } else {
            square
        }

        val avatarsDir = File(filesDir, "avatars").apply { mkdirs() }
        val outFile = File(avatarsDir, "avatar_${System.currentTimeMillis()}.jpg")
        FileOutputStream(outFile).use { stream ->
            finalBitmap.compress(Bitmap.CompressFormat.JPEG, 88, stream)
        }

        if (finalBitmap !== square) finalBitmap.recycle()
        if (square !== rawBitmap) square.recycle()
        rawBitmap.recycle()
        return outFile.absolutePath
    }

    private fun readDynamicSeedColor(): Int? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return null
        return try {
            ContextCompat.getColor(this, android.R.color.system_accent1_500)
        } catch (_: RuntimeException) {
            null
        }
    }

    private fun readDynamicPalette(): Map<String, Int>? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return null
        return try {
            mapOf(
                "primary" to ContextCompat.getColor(this, android.R.color.system_accent1_500),
                "secondary" to ContextCompat.getColor(this, android.R.color.system_accent2_500),
                "tertiary" to ContextCompat.getColor(this, android.R.color.system_accent3_500),
            )
        } catch (_: RuntimeException) {
            null
        }
    }

    private fun readSystemColorSchemes(): Map<String, Map<String, Int>>? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return null
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                val light = mapOf(
                    "primary" to ContextCompat.getColor(this, android.R.color.system_primary_light),
                    "onPrimary" to ContextCompat.getColor(this, android.R.color.system_on_primary_light),
                    "primaryContainer" to ContextCompat.getColor(this, android.R.color.system_primary_container_light),
                    "onPrimaryContainer" to ContextCompat.getColor(this, android.R.color.system_on_primary_container_light),
                    "secondary" to ContextCompat.getColor(this, android.R.color.system_secondary_light),
                    "onSecondary" to ContextCompat.getColor(this, android.R.color.system_on_secondary_light),
                    "secondaryContainer" to ContextCompat.getColor(this, android.R.color.system_secondary_container_light),
                    "onSecondaryContainer" to ContextCompat.getColor(this, android.R.color.system_on_secondary_container_light),
                    "tertiary" to ContextCompat.getColor(this, android.R.color.system_tertiary_light),
                    "onTertiary" to ContextCompat.getColor(this, android.R.color.system_on_tertiary_light),
                    "tertiaryContainer" to ContextCompat.getColor(this, android.R.color.system_tertiary_container_light),
                    "onTertiaryContainer" to ContextCompat.getColor(this, android.R.color.system_on_tertiary_container_light),
                    "error" to ContextCompat.getColor(this, android.R.color.system_error_light),
                    "onError" to ContextCompat.getColor(this, android.R.color.system_on_error_light),
                    "errorContainer" to ContextCompat.getColor(this, android.R.color.system_error_container_light),
                    "onErrorContainer" to ContextCompat.getColor(this, android.R.color.system_on_error_container_light),
                    "surface" to ContextCompat.getColor(this, android.R.color.system_surface_light),
                    "onSurface" to ContextCompat.getColor(this, android.R.color.system_on_surface_light),
                    "onSurfaceVariant" to ContextCompat.getColor(this, android.R.color.system_on_surface_variant_light),
                    "surfaceDim" to ContextCompat.getColor(this, android.R.color.system_surface_dim_light),
                    "surfaceBright" to ContextCompat.getColor(this, android.R.color.system_surface_bright_light),
                    "surfaceContainerLowest" to ContextCompat.getColor(this, android.R.color.system_surface_container_lowest_light),
                    "surfaceContainerLow" to ContextCompat.getColor(this, android.R.color.system_surface_container_low_light),
                    "surfaceContainer" to ContextCompat.getColor(this, android.R.color.system_surface_container_light),
                    "surfaceContainerHigh" to ContextCompat.getColor(this, android.R.color.system_surface_container_high_light),
                    "surfaceContainerHighest" to ContextCompat.getColor(this, android.R.color.system_surface_container_highest_light),
                    "outline" to ContextCompat.getColor(this, android.R.color.system_outline_light),
                    "outlineVariant" to ContextCompat.getColor(this, android.R.color.system_outline_variant_light),
                    "inverseSurface" to ContextCompat.getColor(this, android.R.color.system_surface_dark),
                    "onInverseSurface" to ContextCompat.getColor(this, android.R.color.system_on_surface_dark),
                    "inversePrimary" to ContextCompat.getColor(this, android.R.color.system_primary_dark),
                )
                val dark = mapOf(
                    "primary" to ContextCompat.getColor(this, android.R.color.system_primary_dark),
                    "onPrimary" to ContextCompat.getColor(this, android.R.color.system_on_primary_dark),
                    "primaryContainer" to ContextCompat.getColor(this, android.R.color.system_primary_container_dark),
                    "onPrimaryContainer" to ContextCompat.getColor(this, android.R.color.system_on_primary_container_dark),
                    "secondary" to ContextCompat.getColor(this, android.R.color.system_secondary_dark),
                    "onSecondary" to ContextCompat.getColor(this, android.R.color.system_on_secondary_dark),
                    "secondaryContainer" to ContextCompat.getColor(this, android.R.color.system_secondary_container_dark),
                    "onSecondaryContainer" to ContextCompat.getColor(this, android.R.color.system_on_secondary_container_dark),
                    "tertiary" to ContextCompat.getColor(this, android.R.color.system_tertiary_dark),
                    "onTertiary" to ContextCompat.getColor(this, android.R.color.system_on_tertiary_dark),
                    "tertiaryContainer" to ContextCompat.getColor(this, android.R.color.system_tertiary_container_dark),
                    "onTertiaryContainer" to ContextCompat.getColor(this, android.R.color.system_on_tertiary_container_dark),
                    "error" to ContextCompat.getColor(this, android.R.color.system_error_dark),
                    "onError" to ContextCompat.getColor(this, android.R.color.system_on_error_dark),
                    "errorContainer" to ContextCompat.getColor(this, android.R.color.system_error_container_dark),
                    "onErrorContainer" to ContextCompat.getColor(this, android.R.color.system_on_error_container_dark),
                    "surface" to ContextCompat.getColor(this, android.R.color.system_surface_dark),
                    "onSurface" to ContextCompat.getColor(this, android.R.color.system_on_surface_dark),
                    "onSurfaceVariant" to ContextCompat.getColor(this, android.R.color.system_on_surface_variant_dark),
                    "surfaceDim" to ContextCompat.getColor(this, android.R.color.system_surface_dim_dark),
                    "surfaceBright" to ContextCompat.getColor(this, android.R.color.system_surface_bright_dark),
                    "surfaceContainerLowest" to ContextCompat.getColor(this, android.R.color.system_surface_container_lowest_dark),
                    "surfaceContainerLow" to ContextCompat.getColor(this, android.R.color.system_surface_container_low_dark),
                    "surfaceContainer" to ContextCompat.getColor(this, android.R.color.system_surface_container_dark),
                    "surfaceContainerHigh" to ContextCompat.getColor(this, android.R.color.system_surface_container_high_dark),
                    "surfaceContainerHighest" to ContextCompat.getColor(this, android.R.color.system_surface_container_highest_dark),
                    "outline" to ContextCompat.getColor(this, android.R.color.system_outline_dark),
                    "outlineVariant" to ContextCompat.getColor(this, android.R.color.system_outline_variant_dark),
                    "inverseSurface" to ContextCompat.getColor(this, android.R.color.system_surface_light),
                    "onInverseSurface" to ContextCompat.getColor(this, android.R.color.system_on_surface_light),
                    "inversePrimary" to ContextCompat.getColor(this, android.R.color.system_primary_light),
                )
                mapOf("light" to light, "dark" to dark)
            } else {
                // Android 12-13 (API 31-33) tonal swatches mapped cleanly matching Compose M3
                val light = mapOf(
                    "primary" to ContextCompat.getColor(this, android.R.color.system_accent1_600),
                    "onPrimary" to ContextCompat.getColor(this, android.R.color.system_accent1_0),
                    "primaryContainer" to ContextCompat.getColor(this, android.R.color.system_accent1_100),
                    "onPrimaryContainer" to ContextCompat.getColor(this, android.R.color.system_accent1_900),
                    "secondary" to ContextCompat.getColor(this, android.R.color.system_accent2_600),
                    "onSecondary" to ContextCompat.getColor(this, android.R.color.system_accent2_0),
                    "secondaryContainer" to ContextCompat.getColor(this, android.R.color.system_accent2_100),
                    "onSecondaryContainer" to ContextCompat.getColor(this, android.R.color.system_accent2_900),
                    "tertiary" to ContextCompat.getColor(this, android.R.color.system_accent3_600),
                    "onTertiary" to ContextCompat.getColor(this, android.R.color.system_accent3_0),
                    "tertiaryContainer" to ContextCompat.getColor(this, android.R.color.system_accent3_100),
                    "onTertiaryContainer" to ContextCompat.getColor(this, android.R.color.system_accent3_900),
                    "surface" to ContextCompat.getColor(this, android.R.color.system_neutral1_10),
                    "onSurface" to ContextCompat.getColor(this, android.R.color.system_neutral1_900),
                    "onSurfaceVariant" to ContextCompat.getColor(this, android.R.color.system_neutral2_700),
                    "surfaceContainerLowest" to ContextCompat.getColor(this, android.R.color.system_neutral1_0),
                    "surfaceContainerLow" to ContextCompat.getColor(this, android.R.color.system_neutral1_50),
                    "surfaceContainer" to ContextCompat.getColor(this, android.R.color.system_neutral1_100),
                    "surfaceContainerHigh" to ContextCompat.getColor(this, android.R.color.system_neutral1_100),
                    "surfaceContainerHighest" to ContextCompat.getColor(this, android.R.color.system_neutral1_200),
                    "outline" to ContextCompat.getColor(this, android.R.color.system_neutral2_500),
                    "outlineVariant" to ContextCompat.getColor(this, android.R.color.system_neutral2_200),
                    "inverseSurface" to ContextCompat.getColor(this, android.R.color.system_neutral1_800),
                    "onInverseSurface" to ContextCompat.getColor(this, android.R.color.system_neutral1_50),
                    "inversePrimary" to ContextCompat.getColor(this, android.R.color.system_accent1_200),
                )
                val dark = mapOf(
                    "primary" to ContextCompat.getColor(this, android.R.color.system_accent1_200),
                    "onPrimary" to ContextCompat.getColor(this, android.R.color.system_accent1_800),
                    "primaryContainer" to ContextCompat.getColor(this, android.R.color.system_accent1_700),
                    "onPrimaryContainer" to ContextCompat.getColor(this, android.R.color.system_accent1_100),
                    "secondary" to ContextCompat.getColor(this, android.R.color.system_accent2_200),
                    "onSecondary" to ContextCompat.getColor(this, android.R.color.system_accent2_800),
                    "secondaryContainer" to ContextCompat.getColor(this, android.R.color.system_accent2_700),
                    "onSecondaryContainer" to ContextCompat.getColor(this, android.R.color.system_accent2_100),
                    "tertiary" to ContextCompat.getColor(this, android.R.color.system_accent3_200),
                    "onTertiary" to ContextCompat.getColor(this, android.R.color.system_accent3_800),
                    "tertiaryContainer" to ContextCompat.getColor(this, android.R.color.system_accent3_700),
                    "onTertiaryContainer" to ContextCompat.getColor(this, android.R.color.system_accent3_100),
                    "surface" to ContextCompat.getColor(this, android.R.color.system_neutral1_900),
                    "onSurface" to ContextCompat.getColor(this, android.R.color.system_neutral1_100),
                    "onSurfaceVariant" to ContextCompat.getColor(this, android.R.color.system_neutral2_200),
                    "surfaceContainerLowest" to ContextCompat.getColor(this, android.R.color.system_neutral1_1000),
                    "surfaceContainerLow" to ContextCompat.getColor(this, android.R.color.system_neutral1_900),
                    "surfaceContainer" to ContextCompat.getColor(this, android.R.color.system_neutral1_900),
                    "surfaceContainerHigh" to ContextCompat.getColor(this, android.R.color.system_neutral1_800),
                    "surfaceContainerHighest" to ContextCompat.getColor(this, android.R.color.system_neutral1_800),
                    "outline" to ContextCompat.getColor(this, android.R.color.system_neutral2_400),
                    "outlineVariant" to ContextCompat.getColor(this, android.R.color.system_neutral2_700),
                    "inverseSurface" to ContextCompat.getColor(this, android.R.color.system_neutral1_100),
                    "onInverseSurface" to ContextCompat.getColor(this, android.R.color.system_neutral1_800),
                    "inversePrimary" to ContextCompat.getColor(this, android.R.color.system_accent1_600),
                )
                mapOf("light" to light, "dark" to dark)
            }
        } catch (_: RuntimeException) {
            null
        }
    }

    private fun handleHealthStatus(result: MethodChannel.Result) {
        val sdkStatus = HealthConnectClient.getSdkStatus(this)
        if (sdkStatus != HealthConnectClient.SDK_AVAILABLE) {
            val statusName = when (sdkStatus) {
                HealthConnectClient.SDK_UNAVAILABLE_PROVIDER_UPDATE_REQUIRED -> "update_required"
                else -> "unavailable"
            }
            result.success(
                mapOf(
                    "available" to false,
                    "status" to statusName,
                    "grantedCount" to 0,
                    "requiredCount" to healthPermissions.size,
                    "hasAllPermissions" to false,
                    "hasWeightPermission" to false,
                    "hasActivityReadPermission" to false,
                ),
            )
            return
        }

        activityScope.launch {
            try {
                val client = HealthConnectClient.getOrCreate(this@MainActivity)
                val granted = withContext(Dispatchers.IO) {
                    client.permissionController.getGrantedPermissions()
                }
                val matched = granted.intersect(healthPermissions)
                val hasWeight = granted.contains(
                    HealthPermission.getWritePermission(WeightRecord::class),
                )
                val hasActivityRead = granted.contains(
                    HealthPermission.getReadPermission(StepsRecord::class),
                ) || granted.contains(
                    HealthPermission.getReadPermission(SleepSessionRecord::class),
                )
                result.success(
                    mapOf(
                        "available" to true,
                        "status" to "available",
                        "grantedCount" to matched.size,
                        "requiredCount" to healthPermissions.size,
                        "hasAllPermissions" to matched.containsAll(healthPermissions),
                        "hasWeightPermission" to hasWeight,
                        "hasActivityReadPermission" to hasActivityRead,
                    ),
                )
            } catch (e: Exception) {
                result.error("HEALTH_CONNECT_STATUS_ERROR", e.message, null)
            }
        }
    }

    private fun handleRequestHealthPermissions(result: MethodChannel.Result) {
        val sdkStatus = HealthConnectClient.getSdkStatus(this)
        if (sdkStatus != HealthConnectClient.SDK_AVAILABLE) {
            result.success(
                mapOf(
                    "granted" to false,
                    "hasAllPermissions" to false,
                    "hasWeightPermission" to false,
                    "hasActivityReadPermission" to false,
                    "grantedCount" to 0,
                    "requiredCount" to healthPermissions.size,
                ),
            )
            return
        }
        if (pendingPermissionResult != null) {
            result.error("PERMISSION_IN_PROGRESS", "Permission request already in progress", null)
            return
        }
        pendingPermissionResult = result
        try {
            requestHealthPermissionsLauncher.launch(healthPermissions)
        } catch (e: Exception) {
            pendingPermissionResult = null
            result.error("PERMISSION_LAUNCH_ERROR", e.message, null)
        }
    }

    private fun handleReadActivitySummary(
        startMs: Long,
        endMs: Long,
        result: MethodChannel.Result,
    ) {
        val sdkStatus = HealthConnectClient.getSdkStatus(this)
        if (sdkStatus != HealthConnectClient.SDK_AVAILABLE) {
            result.success(mapOf("days" to emptyList<Map<String, Any>>()))
            return
        }

        activityScope.launch {
            try {
                val client = HealthConnectClient.getOrCreate(this@MainActivity)
                val granted = withContext(Dispatchers.IO) {
                    client.permissionController.getGrantedPermissions()
                }
                val canSteps = granted.contains(
                    HealthPermission.getReadPermission(StepsRecord::class),
                )
                val canSleep = granted.contains(
                    HealthPermission.getReadPermission(SleepSessionRecord::class),
                )
                if (!canSteps && !canSleep) {
                    result.success(mapOf("days" to emptyList<Map<String, Any>>()))
                    return@launch
                }

                val startInstant = Instant.ofEpochMilli(startMs)
                val endInstant = Instant.ofEpochMilli(endMs)
                val zone = ZoneId.systemDefault()
                val stepsByDate = mutableMapOf<String, Long>()
                val sleepMinutesByDate = mutableMapOf<String, Long>()

                withContext(Dispatchers.IO) {
                    if (canSteps) {
                        var pageToken: String? = null
                        do {
                            val response = client.readRecords(
                                ReadRecordsRequest(
                                    recordType = StepsRecord::class,
                                    timeRangeFilter = TimeRangeFilter.between(startInstant, endInstant),
                                    pageToken = pageToken,
                                ),
                            )
                            for (rec in response.records) {
                                val dayKey = rec.startTime.atZone(zone).toLocalDate().format(isoDateFormatter)
                                stepsByDate[dayKey] = (stepsByDate[dayKey] ?: 0L) + rec.count
                            }
                            pageToken = response.pageToken
                        } while (pageToken != null)
                    }

                    if (canSleep) {
                        var pageToken: String? = null
                        // Extend sleep query 12h earlier to capture overnight sleep ending on start date
                        val sleepStart = startInstant.minus(Duration.ofHours(12))
                        do {
                            val response = client.readRecords(
                                ReadRecordsRequest(
                                    recordType = SleepSessionRecord::class,
                                    timeRangeFilter = TimeRangeFilter.between(sleepStart, endInstant),
                                    pageToken = pageToken,
                                ),
                            )
                            for (session in response.records) {
                                if (session.endTime.isBefore(startInstant)) continue
                                val minutes = Duration.between(session.startTime, session.endTime).toMinutes()
                                if (minutes <= 0L) continue
                                val wakeDayKey = session.endTime.atZone(zone).toLocalDate().format(isoDateFormatter)
                                sleepMinutesByDate[wakeDayKey] =
                                    (sleepMinutesByDate[wakeDayKey] ?: 0L) + minutes
                            }
                            pageToken = response.pageToken
                        } while (pageToken != null)
                    }
                }

                val allDates = (stepsByDate.keys + sleepMinutesByDate.keys).sorted()
                val days = allDates.map { date ->
                    mapOf(
                        "date" to date,
                        "steps" to (stepsByDate[date] ?: 0L),
                        "sleepMinutes" to (sleepMinutesByDate[date] ?: 0L),
                    )
                }

                result.success(mapOf("days" to days))
            } catch (e: Exception) {
                result.error("HEALTH_CONNECT_READ_ERROR", e.message, null)
            }
        }
    }

    private fun handleSyncMeasurements(
        items: List<Map<String, Any?>>,
        result: MethodChannel.Result,
    ) {
        val sdkStatus = HealthConnectClient.getSdkStatus(this)
        if (sdkStatus != HealthConnectClient.SDK_AVAILABLE) {
            result.error("HEALTH_CONNECT_UNAVAILABLE", "Health Connect is not available on this device", null)
            return
        }

        activityScope.launch {
            try {
                val client = HealthConnectClient.getOrCreate(this@MainActivity)
                val granted = withContext(Dispatchers.IO) {
                    client.permissionController.getGrantedPermissions()
                }
                val canWeight = granted.contains(HealthPermission.getWritePermission(WeightRecord::class))
                if (!canWeight) {
                    result.error("PERMISSION_DENIED", "Weight write permission is not granted in Health Connect", null)
                    return@launch
                }
                val canFat = granted.contains(HealthPermission.getWritePermission(BodyFatRecord::class))
                val canLean = granted.contains(HealthPermission.getWritePermission(LeanBodyMassRecord::class))
                val canBone = granted.contains(HealthPermission.getWritePermission(BoneMassRecord::class))
                val canWater = granted.contains(HealthPermission.getWritePermission(BodyWaterMassRecord::class))
                val canBmr = granted.contains(HealthPermission.getWritePermission(BasalMetabolicRateRecord::class))

                val records = mutableListOf<Record>()
                var syncedMeasurements = 0

                for (item in items) {
                    val tsMs = (item["timestampMs"] as? Number)?.toLong() ?: continue
                    val weightKg = (item["weightKg"] as? Number)?.toDouble() ?: continue
                    if (!weightKg.isFinite() || weightKg <= 0.0) continue

                    val userId = (item["userId"] as? Number)?.toLong() ?: 0L
                    val instant = Instant.ofEpochMilli(tsMs)
                    val zoneOffset = ZoneId.systemDefault().rules.getOffset(instant)
                    val device = Device(
                        type = Device.TYPE_SCALE,
                        manufacturer = "Xiaomi",
                        model = (item["model"] as? String) ?: "Xiaomi Scale",
                    )

                    fun meta(suffix: String): Metadata = Metadata.autoRecorded(
                        device = device,
                        clientRecordId = "xiaomi_scale_${userId}_${tsMs}_$suffix",
                        clientRecordVersion = tsMs,
                    )

                    records.add(
                        WeightRecord(
                            time = instant,
                            zoneOffset = zoneOffset,
                            weight = Mass.kilograms(weightKg),
                            metadata = meta("weight"),
                        ),
                    )
                    syncedMeasurements++

                    val bodyFatPct = (item["bodyFatPct"] as? Number)?.toDouble()
                    if (canFat && bodyFatPct != null && bodyFatPct.isFinite() && bodyFatPct > 0.0 && bodyFatPct <= 100.0) {
                        records.add(
                            BodyFatRecord(
                                time = instant,
                                zoneOffset = zoneOffset,
                                percentage = Percentage(bodyFatPct),
                                metadata = meta("body_fat"),
                            ),
                        )
                    }

                    val muscleMassKg = (item["muscleMassKg"] as? Number)?.toDouble()
                    if (canLean && muscleMassKg != null && muscleMassKg.isFinite() && muscleMassKg > 0.0) {
                        records.add(
                            LeanBodyMassRecord(
                                time = instant,
                                zoneOffset = zoneOffset,
                                mass = Mass.kilograms(muscleMassKg),
                                metadata = meta("lean_mass"),
                            ),
                        )
                    }

                    val boneMassKg = (item["boneMassKg"] as? Number)?.toDouble()
                    if (canBone && boneMassKg != null && boneMassKg.isFinite() && boneMassKg > 0.0) {
                        records.add(
                            BoneMassRecord(
                                time = instant,
                                zoneOffset = zoneOffset,
                                mass = Mass.kilograms(boneMassKg),
                                metadata = meta("bone_mass"),
                            ),
                        )
                    }

                    val waterPct = (item["waterPct"] as? Number)?.toDouble()
                    if (canWater && waterPct != null && waterPct.isFinite() && waterPct > 0.0 && waterPct <= 100.0) {
                        val waterMassKg = weightKg * (waterPct / 100.0)
                        if (waterMassKg > 0.0) {
                            records.add(
                                BodyWaterMassRecord(
                                    time = instant,
                                    zoneOffset = zoneOffset,
                                    mass = Mass.kilograms(waterMassKg),
                                    metadata = meta("water_mass"),
                                ),
                            )
                        }
                    }

                    val bmr = (item["bmr"] as? Number)?.toDouble()
                    if (canBmr && bmr != null && bmr.isFinite() && bmr > 0.0) {
                        records.add(
                            BasalMetabolicRateRecord(
                                time = instant,
                                zoneOffset = zoneOffset,
                                basalMetabolicRate = Power.kilocaloriesPerDay(bmr),
                                metadata = meta("bmr"),
                            ),
                        )
                    }
                }

                if (records.isNotEmpty()) {
                    withContext(Dispatchers.IO) {
                        client.insertRecords(records)
                    }
                }

                result.success(
                    mapOf(
                        "syncedMeasurements" to syncedMeasurements,
                        "syncedRecords" to records.size,
                    ),
                )
            } catch (e: Exception) {
                result.error("HEALTH_CONNECT_SYNC_ERROR", e.message, null)
            }
        }
    }

    private fun openHealthConnectSettings(): Boolean {
        return try {
            val intent = Intent(HealthConnectClient.ACTION_HEALTH_CONNECT_SETTINGS)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun releaseActiveAudio() {
        try {
            activeAudioTrack?.let { track ->
                if (track.playState == AudioTrack.PLAYSTATE_PLAYING) {
                    track.stop()
                }
                track.release()
            }
        } catch (_: RuntimeException) {
            // Ignore AudioTrack teardown errors.
        } finally {
            activeAudioTrack = null
        }
        try {
            activeToneGenerator?.release()
        } catch (_: RuntimeException) {
            // Ignore ToneGenerator teardown errors.
        } finally {
            activeToneGenerator = null
        }
    }

    private fun generateCompletionChimePcm(): ShortArray {
        val sampleRate = 44100
        val leadInSamples = (sampleRate * 0.045).toInt()
        val note1Samples = (sampleRate * 0.135).toInt()
        val gapSamples = (sampleRate * 0.025).toInt()
        val note2Samples = (sampleRate * 0.270).toInt()
        val tailSamples = (sampleRate * 0.080).toInt()
        val totalSamples = leadInSamples + note1Samples + gapSamples + note2Samples + tailSamples
        val pcm = ShortArray(totalSamples)

        fun renderNote(start: Int, length: Int, freqHz: Double, amplitude: Double) {
            val attackSamples = (sampleRate * 0.008).toInt().coerceAtLeast(1)
            val releaseSamples = (sampleRate * 0.035).toInt().coerceAtLeast(1)
            for (i in 0 until length) {
                val t = i.toDouble() / sampleRate
                val attack = if (i < attackSamples) i.toDouble() / attackSamples else 1.0
                val release = if (i > length - releaseSamples) {
                    (length - i).toDouble() / releaseSamples
                } else {
                    1.0
                }
                val decay = exp(-4.2 * t)
                val envelope = attack * release * (0.35 + 0.65 * decay)
                val fundamental = sin(2.0 * PI * freqHz * t)
                val harmonic = 0.22 * sin(2.0 * PI * (freqHz * 2.0) * t)
                val sample = ((fundamental + harmonic) / 1.22) * amplitude * envelope
                pcm[start + i] = (sample * Short.MAX_VALUE).toInt()
                    .coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt())
                    .toShort()
            }
        }

        // Crisp two-tone rising chime: A5 (880 Hz) -> E6 (1318.5 Hz)
        renderNote(leadInSamples, note1Samples, 880.0, 0.85)
        renderNote(leadInSamples + note1Samples + gapSamples, note2Samples, 1318.51, 0.92)
        return pcm
    }

    private fun playCompletionTone(): Boolean {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            ?: return false

        val musicVol = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
        val notifVol = audioManager.getStreamVolume(AudioManager.STREAM_NOTIFICATION)
        val ringerNormal = audioManager.ringerMode == AudioManager.RINGER_MODE_NORMAL

        val usageAndStream = when {
            musicVol > 0 ->
                AudioAttributes.USAGE_MEDIA to AudioManager.STREAM_MUSIC
            ringerNormal && notifVol > 0 ->
                AudioAttributes.USAGE_NOTIFICATION_EVENT to AudioManager.STREAM_NOTIFICATION
            else -> {
                Log.d("ScaleSound", "Muted: musicVol=$musicVol notifVol=$notifVol ringer=${audioManager.ringerMode}")
                return false
            }
        }

        mainHandler.removeCallbacks(releaseRunnable)
        releaseActiveAudio()

        // Primary: modern AudioTrack PCM chime (reliable on Android 14–17 / Pixel hardware)
        try {
            val pcm = completionChimePcm
            val attributes = AudioAttributes.Builder()
                .setUsage(usageAndStream.first)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            val format = AudioFormat.Builder()
                .setSampleRate(44100)
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                .build()
            val track = AudioTrack.Builder()
                .setAudioAttributes(attributes)
                .setAudioFormat(format)
                .setTransferMode(AudioTrack.MODE_STATIC)
                .setBufferSizeInBytes(pcm.size * 2)
                .build()
            if (track.state != AudioTrack.STATE_UNINITIALIZED) {
                val written = track.write(pcm, 0, pcm.size)
                if (written > 0 && track.state == AudioTrack.STATE_INITIALIZED) {
                    track.play()
                    activeAudioTrack = track
                    mainHandler.postDelayed(releaseRunnable, 1200L)
                    Log.d("ScaleSound", "Played AudioTrack chime (usage=${usageAndStream.first}, frames=$written)")
                    return true
                }
            }
            track.release()
        } catch (e: RuntimeException) {
            Log.w("ScaleSound", "AudioTrack chime failed, falling back to ToneGenerator: ${e.message}")
            releaseActiveAudio()
        }

        // Fallback: legacy ToneGenerator
        return try {
            val generator = ToneGenerator(usageAndStream.second, 95)
            val started = generator.startTone(ToneGenerator.TONE_PROP_BEEP2, 320)
            if (started) {
                activeToneGenerator = generator
                mainHandler.postDelayed(releaseRunnable, 900L)
                Log.d("ScaleSound", "Played fallback ToneGenerator beep (stream=${usageAndStream.second})")
            } else {
                generator.release()
            }
            started
        } catch (e: RuntimeException) {
            Log.w("ScaleSound", "ToneGenerator fallback failed: ${e.message}")
            releaseActiveAudio()
            false
        }
    }

    override fun onDestroy() {
        mainHandler.removeCallbacks(releaseRunnable)
        releaseActiveAudio()
        activityScope.cancel()
        super.onDestroy()
    }
}
