package com.ngstudio.roverblaster.ui.screens

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ngstudio.roverblaster.ui.kit.LocalFeedback
import com.ngstudio.roverblaster.ui.kit.OutlinedText
import com.ngstudio.roverblaster.ui.kit.PIcon
import com.ngstudio.roverblaster.ui.kit.PaperButton
import com.ngstudio.roverblaster.ui.kit.paper
import com.ngstudio.roverblaster.ui.theme.Ink
import com.ngstudio.roverblaster.ui.theme.LocalMenuTheme
import com.ngstudio.roverblaster.ui.theme.Styles
import com.ngstudio.roverblaster.ui.theme.Type
import kotlinx.coroutines.launch

private const val MAX_LEVEL = 10000

/** x position (0..1) of a level node on the zig-zag path. */
private fun lane(l: Int): Float {
    val k = (l - 1) % 8
    return listOf(0.5f, 0.72f, 0.82f, 0.68f, 0.5f, 0.32f, 0.18f, 0.32f)[k]
}

/**
 * The Star Route: every level from 1 to 10,000 bottom-up along a stitched zig-zag path. Tap an open level to play
 * it; tapping a locked one calls [onLocked] (watch-ad unlock in debug, "finish level N first" in release).
 */
@Composable
fun RouteTab(d: HomeData, onPlay: (Int) -> Unit, onLocked: (Int) -> Unit) {
    val th = LocalMenuTheme.current
    val state = rememberLazyListState()
    val scope = rememberCoroutineScope()
    val cur = d.currentLevel
    // reverse layout: index 0 is level 1 at the bottom
    LaunchedEffect(Unit) { state.scrollToItem((cur - 3).coerceAtLeast(0)) }
    Box(Modifier.fillMaxSize()) {
        LazyColumn(Modifier.fillMaxSize(), state = state, reverseLayout = true) {
            items(MAX_LEVEL, key = { it }) { i -> RouteNode(d, i + 1, onPlay, onLocked) }
        }
        // a solid ribbon, so level nodes scrolling underneath never clash with the title
        com.ngstudio.roverblaster.ui.kit.Ribbon("STAR ROUTE", Styles.Purple, Modifier.align(Alignment.TopCenter).padding(top = 2.dp).width(250.dp))
        PaperButton("", Styles.Coral, Modifier.align(Alignment.BottomEnd).padding(14.dp).width(58.dp), icon = "play", height = 56.dp) {
            scope.launch { state.animateScrollToItem((cur - 3).coerceAtLeast(0)) }
        }
    }
}

@Composable
private fun RouteNode(d: HomeData, l: Int, onPlay: (Int) -> Unit, onLocked: (Int) -> Unit) {
    val th = LocalMenuTheme.current
    val fb = LocalFeedback.current
    val boss = l % 10 == 0
    val open = d.isOpen(l)
    val done = d.isDone(l)
    val cur = l == d.currentLevel
    Column(Modifier.fillMaxWidth()) {
        if (l % 50 == 1) {
            Row(Modifier.fillMaxWidth().padding(vertical = 10.dp), horizontalArrangement = Arrangement.Center) {
                Box(Modifier.paper(Styles.Purple, 14.dp, 5.dp).padding(start = 16.dp, end = 16.dp, top = 6.dp, bottom = 11.dp)) {
                    OutlinedText("${d.planetName(l)}  ·  ${l}–${l + 49}", Type.Title.copy(fontSize = 16.sp), Ink.Cream, Ink.Ink, 2.dp)
                }
            }
        }
        Box(Modifier.fillMaxWidth().height(if (boss) 108.dp else 86.dp)) {
            val x0 = lane(l)
            val x1 = lane(l + 1)
            Canvas(Modifier.fillMaxSize()) {
                // stitched path up to the next node
                drawLine(
                    if (done) Ink.Teal else Ink.Paper, Offset(size.width * x0, size.height * 0.5f), Offset(size.width * x1, -size.height * 0.5f),
                    strokeWidth = 7f, pathEffect = PathEffect.dashPathEffect(floatArrayOf(18f, 14f)),
                )
            }
            Box(Modifier.fillMaxSize()) {
                val sz = if (boss) 76.dp else if (cur) 66.dp else 56.dp
                val st = when {
                    cur -> Styles.Coral
                    done -> Styles.Green
                    boss && open -> Styles.Gold
                    open -> Styles.Cream
                    else -> Styles.Grey
                }
                Box(
                    Modifier.align(Alignment.CenterStart)
                        .offset(x = 0.dp)
                        .fillMaxWidth(x0)
                        .padding(start = 0.dp),
                ) {}
                Box(
                    Modifier
                        .align(BiasAlignment(x0))
                        .size(sz, sz + 6.dp)
                        .clickable {
                            if (open) { fb.sound("ui_tap"); onPlay(l) } else { fb.sound("ui_error"); onLocked(l) }
                        }
                        .paper(st, sz / 3, 6.dp),
                    contentAlignment = Alignment.Center,
                ) {
                    Column(Modifier.padding(bottom = 6.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                        when {
                            !open -> PIcon("lock", sz * 0.5f)
                            boss -> PIcon("crown", sz * 0.46f)
                            else -> {}
                        }
                        OutlinedText("$l", Type.Number.copy(fontSize = if (l >= 1000) 12.sp else 16.sp), if (cur || done) Ink.Cream else th.card.text,
                            if (cur) Ink.CoralDark else if (done) Styles.Green.outline else Ink.Ink, if (cur || done) 1.5.dp else 0.dp)
                        if (done) {
                            Row { repeat(3) { k -> PIcon(if (k < d.stars(l)) "star" else "star_empty", 11.dp) } }
                        }
                    }
                }
                if (cur) {
                    Box(Modifier.align(BiasAlignment(x0, -1f)).offset(y = (-8).dp).size(34.dp).clip(CircleShape).background(Ink.Cream), contentAlignment = Alignment.Center) {
                        PIcon("avatar_${d.avatar}", 30.dp, prefix = "pa_")
                    }
                }
            }
        }
    }
}

/** Horizontal bias alignment from a 0..1 lane position. */
private fun BiasAlignment(x: Float, y: Float = 0f) = androidx.compose.ui.BiasAlignment(x * 2f - 1f, y)
