package com.eyeguardian.app

import androidx.compose.ui.semantics.*
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.SystemClock
import android.provider.Settings
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.google.mlkit.vision.face.*
import java.time.*

internal fun advancedPrefs(context: Context) = context.getSharedPreferences("advanced", Context.MODE_PRIVATE)

@Composable
internal fun ViewerModeCard() {
    val context = androidx.compose.ui.platform.LocalContext.current
    val prefs = remember(context) { advancedPrefs(context) }
    var privateMode by remember { mutableStateOf(prefs.getBoolean(PRIVATE_VIEW, false)) }
    Card(Modifier.fillMaxWidth(), shape = androidx.compose.foundation.shape.RoundedCornerShape(20.dp)) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text("Multiple faces", style = MaterialTheme.typography.titleMedium)
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                listOf(false, true).forEach { choice ->
                    FilterChip(
                        selected = privateMode == choice,
                        onClick = {
                            privateMode = choice
                            prefs.edit().putBoolean(PRIVATE_VIEW, choice).apply()
                        },
                        label = { Text(if (choice) "Private" else "Public") },
                        modifier = Modifier.weight(1f)
                    )
                }
            }
            Text(if (privateMode) "Follow the likely viewer and alert me if another face stays in view for 2 seconds. Photos can trigger alerts."
                else "Follow the likely viewer without extra alerts. Larger, centered faces are preferred.",
                style = MaterialTheme.typography.bodyMedium)
        }
    }
}
private fun SharedPreferences.on(key: String) = getBoolean("enabled", false) && getBoolean(key, false)
internal fun SharedPreferences.bedtime(now: Long): Long? {
    if (!on("night")) return null
    return nightStart(Instant.ofEpochMilli(now).atZone(ZoneId.systemDefault()),
        getInt("start", 22*60), getInt("end", 7*60))?.toInstant()?.toEpochMilli()
}

internal class AdvancedChecks(private val context: Context) {
    private val prefs = advancedPrefs(context)
    var tracker = ComfortTracker()
        private set
    fun resetTracking() { tracker = ComfortTracker() }
    fun tiltEnabled() = prefs.on("tilt")
    private var classifier: FaceDetector? = null
    private var stopped = false
    private var brightness = 0
    private var nextRead = 0L
    private var nextNight = 0L
    fun blinks() = prefs.on("blink")
    fun optimized() = prefs.on("optimized")

    @Synchronized fun detector(standard: FaceDetector): FaceDetector {
        if (stopped || !blinks()) return standard
        return classifier ?: FaceDetection.getClient(FaceDetectorOptions.Builder()
            .setClassificationMode(FaceDetectorOptions.CLASSIFICATION_MODE_ALL)
            .build()).also { classifier = it }
    }

    @Synchronized fun close() {
        stopped = true
        classifier?.close()
    }

    fun pose(face: Face): Pose? {
        if (!blinks() && !prefs.on("tilt")) return null
        val left = face.leftEyeOpenProbability
        val right = face.rightEyeOpenProbability
        return Pose(face.headEulerAngleZ, face.headEulerAngleX, face.headEulerAngleY,
            if (left != null && right != null) maxOf(left, right) else null)
    }

    fun evaluate(result: DistanceResult): String? {
        val now = SystemClock.elapsedRealtime()
        val dim = prefs.on("light") && result.ambientLight == AmbientLightLevel.DIM
        if (dim && now >= nextRead) {
            brightness = Settings.System.getInt(context.contentResolver, Settings.System.SCREEN_BRIGHTNESS, -1)
            nextRead = now + 3000
        }
        return tracker.sample(now, result.pose, blinks(), prefs.on("tilt"), dim && brightness >= 190,
            if (prefs.getBoolean("adaptive", false)) 0L else prefs.getInt("seconds", 120) * 1000L)
    }

    fun shouldCheckNight(): Boolean {
        val now = SystemClock.elapsedRealtime()
        if (!prefs.on("night") || now < nextNight) return false
        nextNight = now + 60000
        val start = prefs.bedtime(System.currentTimeMillis()) ?: return false
        return prefs.getLong("nudged", -1) != start
    }

    fun outdoorReminder(): Boolean {
        if (!prefs.on("outdoor")) return false
        val now = LocalDateTime.now()
        val today = now.toLocalDate().toString()
        if (now.hour !in 12..16 || prefs.getString("outdoorReminder", null) == today ||
            today in prefs.getStringSet("outside", emptySet()).orEmpty()) return false
        prefs.edit().putString("outdoorReminder", today).apply()
        return true
    }

    fun claimNight(now: Long): Boolean {
        val start = prefs.bedtime(now) ?: return false
        if (start != prefs.bedtime(System.currentTimeMillis()) || prefs.getLong("nudged", -1) == start) return false
        prefs.edit().putLong("nudged", start).apply()
        return true
    }
}

@Composable
internal fun AdvancedSettings() {
    val context = androidx.compose.ui.platform.LocalContext.current
    val prefs = remember(context) { advancedPrefs(context) }
    var enabled by remember { mutableStateOf(prefs.getBoolean("enabled", false)) }
    var night by remember { mutableStateOf(prefs.getBoolean("night", false)) }
    var outdoor by remember { mutableStateOf(prefs.getBoolean("outdoor", false)) }
    var light by remember { mutableStateOf(prefs.getBoolean("light", false)) }
    var start by remember { mutableIntStateOf(prefs.getInt("start", 1320)) }
    var end by remember { mutableIntStateOf(prefs.getInt("end", 420)) }
    Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(16.dp)) {
            Option("Enable advanced checks", "Choose which reminders you want.", enabled) {
                enabled = it
                prefs.edit().putBoolean("enabled", it).apply()
            }
            if (enabled) {
                Text("Camera checks run in Distance Lab and during background protection, even in other apps. Frames and face readings stay in memory. Estimates can be wrong.")
                @Composable fun toggle(key: String, title: String, note: String, update: (Boolean) -> Unit = {}) {
                    var value by remember(key) { mutableStateOf(prefs.getBoolean(key, false)) }
                    Option(title, note, value) {
                        value = it
                        prefs.edit().putBoolean(key, it).apply()
                        update(it)
                    }
                }
                toggle("optimized", "Optimization mode (Beta)",
                    "Checks less often when your face is out of view or distance alone is steady. Keeps blink sampling fast. Turn off to compare with standard mode.")
                var blink by remember { mutableStateOf(prefs.getBoolean("blink", false)) }
                toggle("blink", "Blink reminders", "Counts time while a face is visible. Open Distance Lab to see the countdown.") { blink = it }
                if (blink) {
                    var adaptive by remember { mutableStateOf(prefs.getBoolean("adaptive", false)) }
                    var seconds by remember { mutableIntStateOf(prefs.getInt("seconds", 120)) }
                    toggle("adaptive", "Only when blinking slows", "Uses two consecutive minutes with fewer than eight detected blinks each.") { adaptive = it }
                    if (!adaptive) {
                        Card(Modifier.fillMaxWidth()) {
                            Column(Modifier.padding(18.dp)) {
                                Text("Every ${seconds / 60}m ${seconds % 60}s", style = MaterialTheme.typography.headlineSmall)
                                Slider(value = seconds.toFloat(), onValueChange = { seconds = it.toInt() },
                                    valueRange = 15f..300f, steps = 18,
                                    modifier = Modifier.semantics { contentDescription = "Blink interval in seconds" },
                                    onValueChangeFinished = { prefs.edit().putInt("seconds", seconds).apply() })
                                Text("15 sec for testing  ·  Recommended default 2 min")
                            }
                        }
                    }
                }
                toggle("tilt", "Head angle", "A 10-second hold triggers a reminder. Check live angles in Distance Lab.")
                toggle("light", "Screen brightness", "Flags high system brightness in dim camera scenes after 20 seconds.") { light = it }
                if (light) {
                    Text("For warmer colors at night, look for Night Light or Eye Comfort in Display.")
                    OutlinedButton(onClick = { runCatching { context.startActivity(Intent(Settings.ACTION_DISPLAY_SETTINGS)) } }) {
                        Text("Open display settings")
                    }
                }
                toggle("night", "Wind down", "During background protection, uses Usage Access to remind you once after 40 minutes of app use in this window.") { night = it }
                if (night) {
                    @Composable fun time(key: String, label: String, value: Int, change: (Int) -> Unit) {
                        OutlinedButton(onClick = {
                            android.app.TimePickerDialog(context, { _, h, m ->
                                val minutes = h*60 + m
                                change(minutes)
                                prefs.edit().putInt(key, minutes).apply()
                            }, value/60, value%60, true).show()
                        }) { Text("$label  ${LocalTime.of(value/60, value%60)}") }
                    }
                    time("start", "Bedtime", start) { start = it }
                    time("end", "Wake up", end) { end = it }
                    if (start == end) Text("Choose different times to enable reminders.")
                }
                toggle("outdoor", "Outdoor time", "One reminder between noon and 5 pm during background protection. Log once a day for 10 XP and a streak day. No location tracking.") { outdoor = it }
                if (outdoor) {
                    var logged by remember { mutableStateOf(prefs.getStringSet("outside", emptySet()).orEmpty()) }
                    val done = LocalDate.now().toString() in logged
                    Button(enabled = !done, onClick = {
                        logged = logged + LocalDate.now().toString()
                        prefs.edit().putStringSet("outside", logged).apply()
                    }) { Text(if (done) "Logged today · +10 XP" else "I spent time outside") }
                }
            }
        }
}

@Composable
private fun Option(title: String, note: String, checked: Boolean, change: (Boolean) -> Unit) {
    Card(Modifier.fillMaxWidth(), shape = androidx.compose.foundation.shape.RoundedCornerShape(22.dp)) {
    Row(Modifier.fillMaxWidth().padding(18.dp), verticalAlignment = androidx.compose.ui.Alignment.CenterVertically) {
        Column(Modifier.weight(1f).padding(end = 10.dp)) {
            Text(title, style = MaterialTheme.typography.titleMedium)
            Text(note, style = MaterialTheme.typography.bodyMedium)
        }
        Switch(checked, change, Modifier.semantics { contentDescription = title })
    }
    }
}
