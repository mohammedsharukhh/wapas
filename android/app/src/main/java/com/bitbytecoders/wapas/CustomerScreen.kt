package com.bitbytecoders.wapas

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay

@Composable
fun CustomerScreen(modifier: Modifier = Modifier) {
    var wallet by remember { mutableStateOf<Wallet?>(null) }
    var target by remember { mutableStateOf(0f) }
    var credited by remember { mutableStateOf(false) }
    var error by remember { mutableStateOf<String?>(null) }
    val shown by animateFloatAsState(target, tween(1200), label = "balance")

    // Poll every 2 seconds so the credit shows up the moment the rider's check finishes.
    LaunchedEffect(Unit) {
        while (true) {
            runCatching { Api.wallet(DEMO_CUSTOMER_ID) }
                .onSuccess { w ->
                    if (w.balanceRupees.toFloat() > target) credited = true
                    target = w.balanceRupees.toFloat(); wallet = w; error = null
                }
                .onFailure { error = it.message }
            if (credited) { delay(3000); credited = false }
            delay(2000)
        }
    }

    Column(modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
        Text("Hi ${wallet?.name ?: ""}", style = MaterialTheme.typography.headlineSmall)
        Column(
            Modifier.fillMaxWidth().background(Color(0x1A00BAF2), RoundedCornerShape(20.dp)).padding(vertical = 32.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Text("Paytm Wallet (sandbox)", color = Color.Gray)
            Text("₹${shown.toInt()}", fontSize = 56.sp, fontWeight = FontWeight.Bold)
            AnimatedVisibility(credited) { Text("✓ Refund received", color = Color(0xFF1B8E3E)) }
        }
        error?.let { Text(it, color = Color.Red) }
        LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            items(wallet?.transactions ?: emptyList()) { t ->
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    Column(Modifier.weight(1f)) {
                        Text(t.decision.replace('_', ' ').replaceFirstChar { it.uppercase() }, fontWeight = FontWeight.Bold)
                        Text(t.reason, style = MaterialTheme.typography.bodySmall)
                    }
                    Text(if (t.amountRupees > 0) "+₹${t.amountRupees.toInt()}" else "₹0")
                }
            }
        }
    }
}
