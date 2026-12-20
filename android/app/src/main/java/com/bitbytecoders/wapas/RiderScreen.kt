package com.bitbytecoders.wapas

import android.content.Context
import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.core.content.FileProvider
import kotlinx.coroutines.launch
import java.io.File

@Composable
fun RiderScreen(modifier: Modifier = Modifier) {
    var pickups by remember { mutableStateOf<List<Order>>(emptyList()) }
    var selected by remember { mutableStateOf<Order?>(null) }
    var error by remember { mutableStateOf<String?>(null) }
    val scope = rememberCoroutineScope()

    suspend fun load() {
        runCatching { Api.pickups() }
            .onSuccess { pickups = it; error = null }
            .onFailure { error = it.message }
    }
    LaunchedEffect(Unit) { load() }

    val order = selected
    if (order != null) {
        PickupScreen(order, modifier) { selected = null; scope.launch { load() } }
        return
    }

    Column(modifier.fillMaxSize().padding(16.dp)) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            Text("Return pickups", style = MaterialTheme.typography.headlineSmall)
            TextButton(onClick = { scope.launch { runCatching { Api.resetDemo() }; load() } }) { Text("Reset demo") }
        }
        error?.let { Text(it, color = Color.Red) }
        if (pickups.isEmpty()) TextButton(onClick = { scope.launch { load() } }) { Text("No pickups. Tap to refresh") }
        LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            items(pickups) { o ->
                Card(Modifier.fillMaxWidth().clickable { selected = o }) {
                    Column(Modifier.padding(16.dp)) {
                        Text(o.productName, fontWeight = FontWeight.Bold)
                        Text("${o.id} · ₹${o.amountRupees.toInt()} · ${o.paymentMode}")
                    }
                }
            }
        }
    }
}

private fun newPhotoUri(context: Context, name: String): Pair<File, Uri> {
    val dir = File(context.cacheDir, "photos").apply { mkdirs() }
    val file = File(dir, "$name-${System.currentTimeMillis()}.jpg")
    return file to FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
}

@Composable
fun PickupScreen(order: Order, modifier: Modifier = Modifier, onBack: () -> Unit) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var otp by remember { mutableStateOf("") }
    var itemFile by remember { mutableStateOf<File?>(null) }
    var sealFile by remember { mutableStateOf<File?>(null) }
    var pending by remember { mutableStateOf<Pair<File, Uri>?>(null) }
    var pendingIsSeal by remember { mutableStateOf(false) }
    var checking by remember { mutableStateOf(false) }
    var result by remember { mutableStateOf<VerifyResult?>(null) }
    var error by remember { mutableStateOf<String?>(null) }

    // System camera app, full-size photo written to our FileProvider uri.
    val camera = rememberLauncherForActivityResult(ActivityResultContracts.TakePicture()) { ok ->
        val p = pending
        if (ok && p != null) { if (pendingIsSeal) sealFile = p.first else itemFile = p.first }
    }
    fun shoot(seal: Boolean) {
        val p = newPhotoUri(context, if (seal) "seal" else "item")
        pending = p; pendingIsSeal = seal
        camera.launch(p.second)
    }

    Column(
        modifier.fillMaxSize().padding(16.dp).verticalScroll(rememberScrollState()),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        TextButton(onClick = onBack) { Text("‹ Pickups") }
        Text(order.productName, style = MaterialTheme.typography.headlineSmall)
        Text(order.productDescription, style = MaterialTheme.typography.bodySmall)
        Text("₹${order.amountRupees.toInt()} · paid by ${order.paymentMode}")

        OutlinedTextField(
            value = otp, onValueChange = { otp = it.filter(Char::isDigit).take(6) },
            label = { Text("Return OTP from customer") },
            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.NumberPassword),
            modifier = Modifier.fillMaxWidth(),
        )
        OutlinedButton(onClick = { shoot(false) }, modifier = Modifier.fillMaxWidth()) {
            Text(if (itemFile == null) "Take phone photo (IMEI visible)" else "Phone photo ✓ (retake)")
        }
        OutlinedButton(onClick = { shoot(true) }, modifier = Modifier.fillMaxWidth()) {
            Text(if (sealFile == null) "Take seal bag photo (optional)" else "Seal photo ✓ (retake)")
        }
        Button(
            enabled = otp.length >= 4 && itemFile != null && !checking,
            onClick = {
                scope.launch {
                    checking = true; error = null; result = null
                    runCatching { Api.verifyReturn(order.id, otp, itemFile!!, sealFile) }
                        .onSuccess { result = it }
                        .onFailure { error = it.message }
                    checking = false
                }
            },
            modifier = Modifier.fillMaxWidth(),
        ) { if (checking) CircularProgressIndicator(Modifier.padding(2.dp)) else Text("Check and refund") }

        error?.let { Text(it, color = Color.Red) }
        result?.let { VerdictCard(it) }
    }
}

@Composable
fun VerdictCard(r: VerifyResult) {
    val v = r.verdict
    val (title, color) = when (v.decision) {
        "full_refund" -> "Full refund sent" to Color(0xFF1B8E3E)
        "partial_refund" -> "Part refund sent" to Color(0xFF1B8E3E)
        else -> "Refund on hold" to Color(0xFFE07B00)
    }
    Card(Modifier.fillMaxWidth()) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(title, color = color, style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold)
            Text(v.reason)
            Text("Same model and colour: ${if (v.match) "Yes" else "No"}")
            Text("Screen intact: ${if (v.screenIntact) "Yes" else "No"}")
            Text("IMEI matches: ${if (v.serialMatch) "Yes" else "No"}")
            Text("Box and accessories: ${if (v.packagingOk) "Yes" else "No"}")
            Text("Damage: ${v.damage}")
            Text("Screen photo: ${if (v.screenPhoto) "Yes" else "No"}")
            if (v.sealNumber.isNotBlank()) Text("Seal: ${v.sealNumber}")
            Text("Credited: ₹${r.creditedRupees.toInt()}", fontWeight = FontWeight.Bold)
        }
    }
}
